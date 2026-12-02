// PICOUSB v0.4.2 native SMF USB host. MIT. UART1 GP4/5, no CTS.
#include <cstdio>
#include <cstdint>
#include "pico/stdlib.h"
#include "hardware/uart.h"
#include "hardware/irq.h"
#include "hardware/sync.h"
#ifdef MIDI_OUTPUT_DIN
#include "din_midi.hpp"
#else
#include "bsp/board_api.h"
#include "tusb.h"
#endif
#include "upload.hpp"
#ifndef SERIAL_BAUD
#define SERIAL_BAUD 9600
#endif
static uint8_t file[FileCap];
static Upload upload(file);
static Smf smf;
static SmfTime timeline;
static Smf::Event ev;
static constexpr unsigned N=65536,M=N-1;
static uint8_t rx[N];
static volatile unsigned head=0,tail=0;
static volatile bool lost=false;
#ifndef MIDI_OUTPUT_DIN
static uint8_t dev=TUSB_INDEX_INVALID_8;
#else
static DinMidi din;
#endif
static uint8_t status=0x11;
static bool playing=false,have=false;
static unsigned cleanup=80,sysexPos=0;
static uint64_t startAt=0,lastRx=0;
static uint32_t inPackets=0,queued=0,completed=0,full=0,events=0,notesOn=0,notesOff=0,late=0,uartFaults=0;
static uint64_t diagDue=0,lastReport=0,blockedSince=0;
static uint32_t flushBytes=0,txCallbacks=0;
static uint8_t txCables=0,rxCables=0;
static constexpr uint8_t scale[]={60,62,64,65,67,69,71,72,71,69,67,65,64,62};
static unsigned diag=0;
static bool diagActive=false;
static void drain(){
 auto*h=uart_get_hw(uart1);
 if(h->rsr&15){lost=true;h->rsr=0;}
 while(uart_is_readable(uart1)){
  uint32_t w=h->dr;unsigned n=(head+1)&M;
  if((w&0xf00)||n==tail){lost=true;continue;}
  rx[head]=uint8_t(w);head=n;
 }
}
static int readHost(){
 uint32_t irq=save_and_disable_interrupts();drain();
 int b=-1;if(tail!=head&&!lost){b=rx[tail];tail=(tail+1)&M;}
 restore_interrupts(irq);return b;
}
static void reply(uint8_t b){uart_putc_raw(uart1,char(b));}
static bool ready(){
#ifdef MIDI_OUTPUT_DIN
 return din.ready();
#else
 return dev!=TUSB_INDEX_INVALID_8&&tuh_midi_mounted(dev);
#endif
}
static bool packet(uint8_t cin,uint8_t a,uint8_t b=0,uint8_t c=0){
 if(!ready())return false;
 uint8_t p[4]={cin,a,b,c}; // virtual cable 0, as in PICOTEST
 #ifdef MIDI_OUTPUT_DIN
 if(!din.write(p)){
#else
 if(!tuh_midi_packet_write(dev,p)){
#endif
++full;if(!blockedSince)blockedSince=time_us_64();return false;}
 ++queued;blockedSince=0;
 #ifndef MIDI_OUTPUT_DIN
 flushBytes+=tuh_midi_write_flush(dev);
#endif
 return true;
}
static bool sysexEnd=false;
static void stopSong(uint8_t s){
 if(playing||have){cleanup=0;sysexEnd=have&&ev.status==0xf0&&sysexPos>0;}
 playing=false;have=false;sysexPos=0;blockedSince=0;upload.reset();status=s;
 printf("Stop state=%02x events=%lu notes=%lu queued=%lu txBytes=%lu\n",unsigned(s),(unsigned long)events,(unsigned long)notesOn,(unsigned long)queued,(unsigned long)completed);
}
#ifndef MIDI_OUTPUT_DIN
extern "C" void tuh_midi_mount_cb(uint8_t idx,const tuh_midi_mount_cb_t* info){
 if(dev==TUSB_INDEX_INVALID_8&&info->tx_cable_count){dev=idx;cleanup=80;sysexEnd=false;diag=0;diagActive=true;diagDue=time_us_64()+500000;blockedSince=0;
 txCables=info->tx_cable_count;rxCables=info->rx_cable_count;
 printf("MIDI mounted index=%u addr=%u IN=%u OUT=%u\n",unsigned(idx),unsigned(info->daddr),unsigned(rxCables),unsigned(txCables));}
}
extern "C" void tuh_midi_umount_cb(uint8_t idx){
 if(dev==idx){stopSong(0x15);dev=TUSB_INDEX_INVALID_8;cleanup=80;sysexEnd=false;diagActive=false;txCables=rxCables=0;}
}
extern "C" void tuh_midi_rx_cb(uint8_t idx,uint32_t num_bytes){
 (void)num_bytes;uint8_t p[4];while(tuh_midi_packet_read(idx,p))++inPackets;
}
extern "C" void tuh_midi_tx_cb(uint8_t idx,uint32_t num_bytes){if(idx==dev){completed+=num_bytes;++txCallbacks;}}
#endif
static bool allowed(const Smf::Event&e){
 if(e.status!=0xf0||e.len<2||e.len>128||e.body[e.len-1]!=0xf7)return false;
 const uint8_t*p=e.body;for(uint32_t i=0;i+1<e.len;++i)if(p[i]&128)return false;
 if(e.len>=10&&p[0]==0x41&&p[1]<32&&p[2]==0x42&&p[3]==0x12&&(p[4]==0x40||p[4]==0x41)){
  unsigned sum=0;for(uint32_t i=4;i+1<e.len;++i)sum+=p[i];return (sum&127)==0;
 }
 return (e.len==5&&p[0]==0x7e&&p[2]==9&&p[3]>=1&&p[3]<=3)
 ||(e.len==7&&p[0]==0x7f&&p[1]==0x7f&&p[2]==4&&(p[3]==1||p[3]==3));
}
// Original PICOTEST sequence, once per mount: CC120, piano, ascending/descending scale.
static void diagnostic(){
 if(!diagActive||!ready()||cleanup<80||time_us_64()<diagDue)return;
 if(diag==0){if(packet(0xb,0xb0,120,0)){++diag;diagDue=time_us_64()+30000;}return;}
 if(diag==1){if(packet(0xc,0xc0,0,0)){++diag;diagDue=time_us_64()+100000;}return;}
 unsigned step=(diag-2)/2;bool off=(diag-2)&1;
 if(step>=sizeof(scale)){diagActive=false;printf("Startup scale finished\n");return;}
 if(packet(off?8:9,off?0x80:0x90,scale[step],off?0:90)){
  ++diag;diagDue=time_us_64()+(off?60000:240000);
 }
}
static void playback(){
 if(!ready())return;
 if(sysexEnd){if(packet(5,0xf7))sysexEnd=false;return;}
 if(cleanup<80){
  static const uint8_t cc[]={120,64,66,67,123};
  if(packet(0xb,uint8_t(0xb0|(cleanup/5)),cc[cleanup%5],0))++cleanup;
  return;
 }
 if(!playing||diagActive)return;
 if(!have){
  int r=smf.next(ev);if(r<=0){stopSong(r==0?0x11:0x15);return;}
  have=true;sysexPos=0;++events;
  if(!timeline.advance(ev.tick)){stopSong(0x15);return;}
 }
 uint64_t now=time_us_64();if(now<startAt||now-startAt<timeline.us)return;
 if(ev.status==0xff){
  if(ev.meta==0x51)timeline.tempo=Smf::be(ev.body,3);
  have=false;return;
 }
 if(ev.status<0xf0){
  if(packet(ev.status>>4,ev.status,ev.a,ev.n==2?ev.b:0)){
   if((ev.status&0xf0)==0x90&&ev.b)++notesOn;
   if((ev.status&0xf0)==0x80||((ev.status&0xf0)==0x90&&!ev.b))++notesOff;
   if(now-startAt-timeline.us>10000)++late;
   have=false;
  }
  return;
 }
 if(!allowed(ev)){have=false;return;}
 unsigned total=1+ev.len,left=total-sysexPos,n=left>3?3:left;
 uint8_t p[3]={};for(unsigned i=0;i<n;++i){unsigned j=sysexPos+i;p[i]=j?ev.body[j-1]:0xf0;}
 if(packet(left>3?4:uint8_t(4+n),p[0],p[1],p[2])){
  sysexPos+=n;if(sysexPos==total){
   if(ev.len==5&&ev.body[0]==0x7e&&ev.body[2]==9)startAt+=50000;
   have=false;sysexPos=0;
  }
 }
}
int main(){
 #ifdef MIDI_OUTPUT_DIN
 gpio_init(PICO_DEFAULT_LED_PIN);gpio_set_dir(PICO_DEFAULT_LED_PIN,GPIO_OUT);
 stdio_init_all();printf("PICODIN experimental v0.5.0 baud=%u\n",unsigned(SERIAL_BAUD));
#else
 board_init();stdio_init_all();printf("PICONATIVE v0.4.2 baud=%u\n",unsigned(SERIAL_BAUD));
#endif
 uart_init(uart1,SERIAL_BAUD);gpio_set_function(4,GPIO_FUNC_UART);gpio_set_function(5,GPIO_FUNC_UART);
 uart_set_format(uart1,8,1,UART_PARITY_NONE);uart_set_hw_flow(uart1,false,false);uart_set_fifo_enabled(uart1,true);
 irq_set_exclusive_handler(UART1_IRQ,drain);irq_set_enabled(UART1_IRQ,true);uart_set_irq_enables(uart1,true,false);
#ifdef MIDI_OUTPUT_DIN
 if(!din.init()){printf("PIO init failed\n");for(;;){gpio_put(PICO_DEFAULT_LED_PIN,1);sleep_ms(100);gpio_put(PICO_DEFAULT_LED_PIN,0);sleep_ms(100);}}
 diagActive=true;diagDue=time_us_64()+500000;
#else
 tusb_rhport_init_t init{};init.role=TUSB_ROLE_HOST;init.speed=TUSB_SPEED_FULL;
 if(!tusb_init(0,&init)){for(;;){board_led_write(true);sleep_ms(100);board_led_write(false);sleep_ms(100);}}
 #endif
 for(;;){
#ifdef MIDI_OUTPUT_DIN
  din.service();
#else
  tuh_task();
#endif
  if(lost){++uartFaults;uint32_t irq=save_and_disable_interrupts();tail=head;lost=false;restore_interrupts(irq);stopSong(0x15);}
  int b=readHost();uint64_t now=time_us_64();
  if(b>=0){
   lastRx=now;
   if(playing){if(b==0x18){stopSong(0x12);reply(status);}else if(b==0x3f)reply(status);}
   else if(upload.phase==Upload::Ready&&b==0x50){
    if(ready()&&!diagActive&&cleanup==80&&smf.validate(file,upload.size)){
     timeline={};timeline.ppqn=smf.ppqn;have=false;startAt=time_us_64()+10000;blockedSince=0;events=notesOn=notesOff=late=0;playing=true;status=0x10;lastRx=time_us_64();
    }else{upload.reset();status=0x15;}
    reply(status);
   }else if(upload.phase==Upload::Idle&&b==0x54){if(ready()&&!diagActive){diag=0;diagActive=true;diagDue=now;reply(6);}else reply(0x15);}
   else if(upload.phase==Upload::Idle&&b==0x3f)reply(status);
   else if(upload.phase==Upload::Idle&&b==0x18){reply(0x12);}
   else{uint8_t r=upload.byte(uint8_t(b));if(r)reply(r);}
  }
  now=time_us_64();
  if(playing&&now-lastRx>3000000)stopSong(0x17);
  if(!playing&&upload.phase!=Upload::Idle&&now-lastRx>3000000){upload.reset();status=0x17;}
  // Idle-only diagnostic request: ASCII T, no unsolicited RS232 replies.
  diagnostic();
  for(unsigned i=0;i<16;++i)playback();
  now=time_us_64(); // sample AFTER playback; no stale unsigned subtraction
  if(playing&&blockedSince&&now>=blockedSince&&now-blockedSince>5000000){printf("USB queue blocked >5s\n");stopSong(0x15);}
  if(diagActive&&blockedSince&&now>=blockedSince&&now-blockedSince>5000000){diagActive=false;blockedSince=0;printf("Startup USB queue blocked >5s\n");}
  if(now-lastReport>=2000000){
   lastReport=now;
#ifdef MIDI_OUTPUT_DIN
   printf("DIN ready=%u state=%02x test=%u events=%lu on=%lu off=%lu queued=%lu bytesToPIO=%lu pending=%u full=%lu late=%lu uartFault=%lu\n",unsigned(ready()),unsigned(status),unsigned(diagActive),(unsigned long)events,(unsigned long)notesOn,(unsigned long)notesOff,(unsigned long)queued,(unsigned long)din.submitted(),din.pending(),(unsigned long)full,(unsigned long)late,(unsigned long)uartFaults);
#else
   printf("USB=%u state=%02x test=%u events=%lu on=%lu off=%lu queued=%lu txBytes=%lu full=%lu late=%lu uartFault=%lu in=%lu tick=%llu us=%llu\n",
    unsigned(ready()),unsigned(status),unsigned(diagActive),(unsigned long)events,(unsigned long)notesOn,(unsigned long)notesOff,(unsigned long)queued,(unsigned long)completed,(unsigned long)full,(unsigned long)late,(unsigned long)uartFaults,(unsigned long)inPackets,(unsigned long long)timeline.tick,(unsigned long long)timeline.us);
   printf("USB cables IN=%u OUT=%u flushBytes=%lu txCallbacks=%lu\n",unsigned(rxCables),unsigned(txCables),(unsigned long)flushBytes,(unsigned long)txCallbacks);
 #endif
  }
#ifdef MIDI_OUTPUT_DIN
  din.service();gpio_put(PICO_DEFAULT_LED_PIN,ready()?(diagActive?((time_us_64()/120000)&1):true):false);
#else
  if(ready())flushBytes+=tuh_midi_write_flush(dev);
  board_led_write(ready()?(diagActive?((board_millis()/120)&1):true):((board_millis()/500)&1));
#endif
 }
}
