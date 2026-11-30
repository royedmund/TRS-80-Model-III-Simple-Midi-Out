/**
 * Native-file firmware for PICOFILE v2.0/v2.1 (RP2350 Pico 2). MIT.
 * UART0 GP1 RX / GP0 TX at HOST_BAUD (8N1). GP3 software RTS:
 * low = ready, high = pause, through MAX3232 to host CTS. GP2 reserved.
 * UART1 GP4 MIDI OUT at 31250 baud. No Arduino or stdio UART.
 * ISR and masked foreground share RX ring; foreground owns all parser
 * and playback state. No allocation or second-core synchronization.
 * Lifecycle: handshake, size/CRC, ACK blocks, validate, local playback,
 * EOF/cancel/fault cleanup. Only solicited replies, heartbeat watchdog.
 */
#include "pico/stdlib.h"
#include "hardware/uart.h"
#include "hardware/irq.h"
#include "hardware/sync.h"
#include "hardware/timer.h"
#include "upload.hpp"
#include <initializer_list>
#ifndef HOST_BAUD
#define HOST_BAUD 9600UL
#endif
// Original SMF retained in fixed SRAM; no merged file copy.
static uint8_t file[FileCap];
static Upload upload(file);
static Smf smf;
static SmfTime songTime;
static Smf::Event ev;
static uint64_t startAt=0,lastRx=0;
static uint8_t status=0x11;
static bool playing=false,have=false,clockStarted=false;
static uint64_t nextPulse=0;
static unsigned txPos=0;
static constexpr unsigned RxCap=4096;
static volatile uint8_t rx[RxCap];
static volatile unsigned head=0,tail=0;
static volatile bool lost=false;
// IRQ or interrupt-masked foreground entry. High-water RTS leaves
// more than 1 KiB of ring headroom for in-flight bytes.
static void drain(){
 auto*h=uart_get_hw(uart0);if(h->rsr&15){lost=true;h->rsr=0;}
 while(uart_is_readable(uart0)){uint32_t w=h->dr;unsigned n=(head+1)&(RxCap-1);
  if((w&0xf00)||n==tail){lost=true;continue;}rx[head]=uint8_t(w);head=n;}
 if(((head-tail)&(RxCap-1))>=3072)gpio_put(3,1);
}
// Read one byte; resume at the low-water threshold.
static int readHost(){
 uint32_t irq=save_and_disable_interrupts();drain();int b=-1;
 if(head!=tail&&!lost){b=rx[tail];tail=(tail+1)&(RxCap-1);}
 if(((head-tail)&(RxCap-1))<=1024)gpio_put(3,0);
 restore_interrupts(irq);return b;
}
// Host polls a single response at a time; no async bytes to overflow its UART.
static void reply(uint8_t b){uart_putc_raw(uart0,char(b));}
// Bounded blocking cleanup only at EOF/cancel/fault; no GM remap.
// Terminate partial SysEx before channel cleanup.
static void silence(){
 // Finish already queued bytes, then explicit status for each channel.
 uart_tx_wait_blocking(uart1);
 if(have&&ev.status==0xf0&&txPos)uart_putc_raw(uart1,char(0xf7));
 for(unsigned ch=0;ch<16;++ch)for(uint8_t c:{uint8_t(120),uint8_t(64),uint8_t(66),uint8_t(67),uint8_t(123)}){
  uart_putc_raw(uart1,char(0xb0|ch));uart_putc_raw(uart1,char(c));uart_putc_raw(uart1,0);}
}
// Preserve terminal status for later host polling; stop even on cable loss.
static void stopSong(uint8_t s){playing=false;upload.reset();if(clockStarted){uart_putc_raw(uart1,char(0xfc));clockStarted=false;}silence();have=false;status=s;}
static bool allowed(const Smf::Event&e){
 // Complete universal GM1/GM2/Off, master volume/fine tuning and
 // checksum-validated restricted Roland GS DT1; no arbitrary patch writes.
 if(e.status!=0xf0||e.len<2||e.body[e.len-1]!=0xf7)return false;
 if(e.len>128)return false;
 const uint8_t*p=e.body;for(uint32_t i=0;i+1<e.len;++i)if(p[i]&128)return false;
 if(e.len>=10&&p[0]==0x41&&p[1]<32&&p[2]==0x42&&p[3]==0x12&&(p[4]==0x40||p[4]==0x41)){unsigned sum=0;for(uint32_t i=4;i+1<e.len;++i)sum+=p[i];return (sum&127)==0;}
 return (e.len==5&&p[0]==0x7e&&p[2]==9&&p[3]>=1&&p[3]<=3)
 ||(e.len==7&&p[0]==0x7f&&p[1]==0x7f&&p[2]==4&&(p[3]==1||p[3]==3));
}
// Bounded scheduler step; time units are 1/24 of an SMF tick so MIDI
// Clock and notes share the same rational tempo timeline. Check UART
// readiness before each byte; no deep output FIFO.
static void playback(){
 if(!playing)return;
 // bounded parser work per loop; no deep TX FIFO, poll host between bytes.
 if(!have){int r=smf.next(ev);if(r<=0){stopSong(r==0?0x11:0x15);return;}
  have=true;txPos=0;}
 uint64_t now=time_us_64();
 if(!clockStarted){if(now+2000<startAt||!uart_is_writable(uart1))return;uart_putc_raw(uart1,char(0xfa));clockStarted=true;return;}
 // Only insert realtime clock between complete MIDI messages; native DIN
 // serialization still limits dense passages. Fractional PPQN supported.
 if(!txPos&&nextPulse<=ev.tick*24){
  if(!songTime.advance(nextPulse)){stopSong(0x15);return;}
  if(now<startAt||now-startAt<songTime.us||!uart_is_writable(uart1))return;
  uart_putc_raw(uart1,char(0xf8));nextPulse+=smf.ppqn;return;
 }
 if(!songTime.advance(ev.tick*24)){stopSong(0x15);return;}
 if(now<startAt||now-startAt<songTime.us)return;
 if(ev.status==0xff){if(ev.meta==0x51)songTime.tempo=Smf::be(ev.body,3);have=false;return;}
 if(ev.status>=0xf0&&!allowed(ev)){have=false;return;}
 if(!uart_is_writable(uart1))return;
 uint8_t b=txPos==0?ev.status:ev.status<0xf0?(txPos==1?ev.a:ev.b):ev.body[txPos-1];
 uart_putc_raw(uart1,char(b));++txPos;
 if(txPos==1+(ev.status<0xf0?ev.n:ev.len)){
  if(ev.status==0xf0&&ev.len==5&&ev.body[0]==0x7e&&ev.body[2]==9)startAt+=50000;
  have=false;
 }
}
int main(){
 gpio_init(3);gpio_put(3,1);gpio_set_dir(3,GPIO_OUT);
 uart_init(uart0,HOST_BAUD);uart_set_format(uart0,8,1,UART_PARITY_NONE);
 uart_set_fifo_enabled(uart0,true);uart_set_hw_flow(uart0,false,false);
 gpio_set_function(0,GPIO_FUNC_UART);gpio_set_function(1,GPIO_FUNC_UART);
 uart_init(uart1,31250);uart_set_format(uart1,8,1,UART_PARITY_NONE);
 uart_set_fifo_enabled(uart1,false);uart_set_hw_flow(uart1,false,false);gpio_set_function(4,GPIO_FUNC_UART);
 irq_set_exclusive_handler(UART0_IRQ,drain);irq_set_enabled(UART0_IRQ,true);uart_set_irq_enables(uart0,true,false);
 gpio_put(3,0);
 while(true){
  if(lost){uint32_t irq=save_and_disable_interrupts();tail=head;lost=false;restore_interrupts(irq);
   if(playing)stopSong(0x15);else{upload.reset();status=0x15;}}
  int b=readHost();uint64_t now=time_us_64();
  if(b>=0){lastRx=now;
   if(playing){if(b==0x18){stopSong(0x12);reply(status);}else if(b==0x3f)reply(status);}
   // Validate the complete file before playing; pause host during validation.
   else if(upload.phase==Upload::Ready&&b==0x50){
    gpio_put(3,1);
    if(smf.validate(file,upload.size)){songTime={};songTime.ppqn=uint32_t(smf.ppqn)*24;have=false;nextPulse=0;clockStarted=false;startAt=time_us_64()+10000;playing=true;status=0x10;}
    else{upload.reset();status=0x15;}gpio_put(3,0);reply(status);
   }else if(upload.phase==Upload::Idle&&b==0x3f)reply(status);
   else{uint8_t r=upload.byte(uint8_t(b));if(r)reply(r);}
  }
  // Heartbeat is independent of song rests; incomplete uploads also expire.
  if(playing&&now-lastRx>3000000)stopSong(0x17);
  if(!playing&&upload.phase!=Upload::Idle&&now-lastRx>3000000){upload.reset();status=0x17;}
  playback();tight_loop_contents();
 }
}
