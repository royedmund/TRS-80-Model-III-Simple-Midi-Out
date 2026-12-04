// MIT. Experimental native USB MIDI player for MIDIPLAY/CMD.
#include <cstdio>
#include <cstdint>
#include "pico/stdlib.h"
#include "hardware/uart.h"
#include "hardware/irq.h"
#include "hardware/sync.h"
#include "usb_hcd.h"
#include "otg_midi.h"
#include "upload.hpp"
#include "live_midi.hpp"
#include "scheduler.hpp"
static LiveMidi liveMidi;
static PacketQueue<128> liveQueue;
static MidiPacer pacer;
static TimingStats timing;
static bool live=false,liveClosing=false,liveDiscard=false,liveSysexOpen=false,reportPending=false;
static uint32_t liveOverflow=0;
static uint64_t usbMaxUs=0;
static uint8_t gmPart=0;
#ifdef MIDI_VISUAL
#include "visual.hpp"
static VisualActivity activity;
#endif
#ifndef SERIAL_BAUD
#define SERIAL_BAUD 19200
#endif
static uint8_t arena[FileCap];
static Upload upload(arena);
static Smf smf;
static SmfTime timeline;
static Smf::Event ev;
static constexpr unsigned N=8192,M=N-1;
static uint8_t rx[N];
static volatile unsigned head=0,tail=0;
static volatile bool lost=false;
static volatile unsigned rxPeak=0;
static bool mounted=false,playing=false,have=false,gmInit=false,attached=false;
static uint8_t status=0x11;
static uint32_t pos=0,events=0,late=0,skipped=0;
static uint64_t startAt=0,lastRx=0,nextAttach=0,lastReport=0,readyAt=0;
static uint32_t hostBytes=0,handshakes=0,uartFaults=0;
static bool ready(){return mounted&&time_us_64()>=readyAt;}
static unsigned cleanup=80;
static bool gentleCleanup=false;
static bool terminateSysex=false;
static void drain(){
 auto*h=uart_get_hw(uart1);
 if(h->rsr&15){lost=true;h->rsr=0;}
 while(uart_is_readable(uart1)){
  uint32_t w=h->dr;unsigned n=(head+1)&M;
  if((w&0xf00)||n==tail){lost=true;continue;}
  rx[head]=uint8_t(w);head=n;
  const unsigned used=(n-tail)&M;if(used>rxPeak)rxPeak=used;
 }
}
static int readHost(){
 uint32_t i=save_and_disable_interrupts();drain();
 int b=-1;if(tail!=head&&!lost){b=rx[tail];tail=(tail+1)&M;}
 restore_interrupts(i);return b;
}
static void reply(uint8_t b){uart_putc_raw(uart1,char(b));}
static void resetMetrics(){
 timing={};liveQueue.reset();liveOverflow=0;usbMaxUs=0;
 events=late=skipped=0;
 uint32_t irq=save_and_disable_interrupts();rxPeak=(head-tail)&M;restore_interrupts(irq);
}
static void stop(uint8_t s){
 if(playing||live){
  cleanup=0;gentleCleanup=s==0x11;
  terminateSysex=terminateSysex||liveSysexOpen||(gmInit&&gmPart==1)||(have&&ev.status==0xf0&&pos>0);
  // A failed raw session must not reinterpret its remaining data as commands.
  if(live&&!liveClosing&&s!=0x11)liveDiscard=true;
 }
 reportPending=true;
 live=liveClosing=liveSysexOpen=false;liveMidi.reset();liveQueue.clear();
 playing=have=gmInit=false;gmPart=0;pos=0;upload.reset();status=s;
#ifdef MIDI_VISUAL
 activity.clear();
#endif
}
static void fault(){
 stop(0x15);mounted=false;cleanup=80;terminateSysex=false;
 // Require physical disconnect or power-cycle after ambiguous transfer.
 nextAttach=UINT64_MAX;
 printf("USB fault: use synthesizer panic if needed; unplug/replug adapter\n");
}
static bool packet(uint8_t cin,uint8_t a,uint8_t b=0,uint8_t c=0){
 if(!ready())return false;
 // All callers gate dispatch on the pacer. The USB transaction itself
 // is still blocking in the existing HCD; no additional pacing sleep.
 const uint64_t before=time_us_64();
 if(!pacer.ready(before))return false;
 if(!otg_send(cin,a,b,c,false)){fault();return false;}
 const uint64_t after=time_us_64(),elapsed=after-before;
 if(elapsed>usbMaxUs)usbMaxUs=elapsed;
 pacer.sent(after);
 return true;
}
// Accept complete, well-formed SysEx only; reject GM Off/GM2 mode changes
// in this GM1 player; do not send vendor-specific parameter writes.
static bool allowed(const Smf::Event&e){
 if(e.status!=0xf0||e.len<2||e.len>128||e.body[e.len-1]!=0xf7)return false;
 const uint8_t*p=e.body;
 for(uint32_t i=0;i+1<e.len;++i)if(p[i]&128)return false;
 return (e.len==5&&p[0]==0x7e&&p[2]==9&&p[3]==1)
 ||(e.len==7&&p[0]==0x7f&&p[2]==4&&(p[3]==1||p[3]==3));
}
static void playback(){
 if(!ready())return;
 if(!pacer.ready(time_us_64()))return;
 if(terminateSysex){if(packet(5,0xf7))terminateSysex=false;return;}
 if(cleanup<80){
  static const uint8_t cc[]={120,64,66,67,123};
  if(gentleCleanup&&cleanup%5==0){++cleanup;return;}
  if(packet(0xb,uint8_t(0xb0|cleanup/5),cc[cleanup%5],0))++cleanup;
  return;
 }
 if(live){
  if(const MidiPacket* queued=liveQueue.front()){
   const MidiPacket e=*queued;
   const uint64_t dispatch=time_us_64();
   if(packet(e.cin,e.a,e.b,e.c)){
    timing.observe(e.due,dispatch);++events;
    late=uint32_t(timing.over10ms);
    liveQueue.pop();
    if(e.cin==4&&e.a==0xf0)liveSysexOpen=true;
    if(e.cin>=5&&e.cin<=7)liveSysexOpen=false;
    if(e.cin>=8&&e.cin<=14){
#ifdef MIDI_VISUAL
     activity.observe(e.a,e.b,e.c);
#endif
    }
   }
   return;
  }
  if(liveClosing)stop(0x11);
  return;
 }
 if(!playing)return;
 if(gmInit){
  if(gmPart==0){if(packet(4,0xf0,0x7e,0x7f))gmPart=1;}
  else if(packet(7,9,1,0xf7)){gmPart=0;gmInit=false;startAt=time_us_64()+100000;}
  return;
 }
 if(!have){
  int r=smf.next(ev);
  if(r<=0){stop(r==0?0x11:0x15);return;}
  have=true;pos=0;++events;
  if(!timeline.advance(ev.tick)){stop(0x15);return;}
 }
 uint64_t now=time_us_64();
 if(now<startAt||now-startAt<timeline.us)return;
 if(ev.status==0xff){
  if(ev.meta==0x51)timeline.tempo=Smf::be(ev.body,3);
  have=false;return;
 }
 if(ev.status<0xf0){
  const uint64_t dispatch=time_us_64();
  if(packet(ev.status>>4,ev.status,ev.a,ev.n==2?ev.b:0)){
   #ifdef MIDI_VISUAL
   activity.observe(ev.status,ev.a,ev.n==2?ev.b:0);
#endif
   timing.observe(timeline.us,dispatch-startAt);late=uint32_t(timing.over10ms);
   have=false;
  }return;
 }
 if(!allowed(ev)){++skipped;have=false;return;}
 unsigned total=1+ev.len,left=total-pos,n=left>3?3:left;
 uint8_t p[3]={};
 for(unsigned i=0;i<n;++i){unsigned j=pos+i;p[i]=j?ev.body[j-1]:0xf0;}
 if(packet(left>3?4:uint8_t(4+n),p[0],p[1],p[2])){
  pos+=n;
  if(pos==total){if(ev.len==5&&ev.body[0]==0x7e&&ev.body[2]==9){startAt+=100000;
#ifdef MIDI_VISUAL
   activity.clear();
#endif
  }have=false;pos=0;}
 }
}
static void hostByte(uint8_t b){
 lastRx=time_us_64();++hostBytes;
 if(liveDiscard){if(b==0xf4)liveDiscard=false;return;}
 if(live){
  if(b==0xf4){liveClosing=true;return;}
  if(liveClosing||!ready())return;
  if(!liveMidi.byte(b,[](uint8_t cin,uint8_t a,uint8_t x,uint8_t y){
   return liveQueue.push({cin,a,x,y,time_us_64()});
  })){
   ++liveOverflow;stop(0x15); // overflow is fatal, never silently overwrite notes
  }
  return;
 }
 if(!playing&&upload.phase==Upload::Idle&&b==0x58){
  // Accept new events into the queue; service outstanding cleanup first.
  resetMetrics();liveMidi.reset();live=true;liveClosing=false;
  status=ready()?0x10:0x15;lastRx=time_us_64();return;
 }
#ifdef MIDI_VISUAL
 if(b==0x57&&(playing||upload.phase==Upload::Idle)){
  uint8_t frame[32];activity.snapshot(frame);reply(status);
  for(uint8_t v:frame)reply(v);
  return;
 }
 if(b==0x56&&!playing&&upload.phase==Upload::Idle){reply(0x56);return;}
#endif
 if(playing){
  if(b==0x18){stop(0x12);reply(status);}
  else if(b==0x3f)reply(status);
  return;
 }
 if(upload.phase==Upload::Idle){
  if(b==0x3f){reply(status);return;}
  if(b==0x18){reply(0x12);return;}
  if(b==0xa5){++handshakes;
   if(!ready()||cleanup<80||terminateSysex){reply(0x15);printf("UART1 A5 -> 15 (USB not ready)\n");return;}
   printf("UART1 A5 -> 06 (upload handshake)\n");
  }
 }
 if(upload.phase==Upload::Ready&&b==0x50){
  if(ready()&&cleanup==80&&smf.validate(arena,upload.size)){
   timeline={};timeline.ppqn=smf.ppqn;resetMetrics();pos=0;gmPart=0;
   have=false;playing=gmInit=true;status=0x10;lastRx=time_us_64();
#ifdef MIDI_VISUAL
   activity.clear();
#endif
  }else{upload.reset();status=0x15;}
  reply(status);return;
 }
 uint8_t r=upload.byte(b);if(r)reply(r);
}
int main(){
 stdio_init_all();gpio_init(PICO_DEFAULT_LED_PIN);gpio_set_dir(PICO_DEFAULT_LED_PIN,GPIO_OUT);
 sleep_ms(1000);
 #ifdef MIDI_VISUAL
 printf("PICOOTGV v0.5.0-alpha.1 unified scheduler baud=%u\n",unsigned(SERIAL_BAUD));
 activity.clear();
#else
 printf("PICOOTG v0.5.0-alpha.1 unified scheduler baud=%u\n",unsigned(SERIAL_BAUD));
#endif
 uart_init(uart1,SERIAL_BAUD);gpio_set_function(4,GPIO_FUNC_UART);gpio_set_function(5,GPIO_FUNC_UART);
 uart_set_format(uart1,8,1,UART_PARITY_NONE);uart_set_hw_flow(uart1,false,false);uart_set_fifo_enabled(uart1,true);
 irq_set_exclusive_handler(UART1_IRQ,drain);irq_set_enabled(UART1_IRQ,true);uart_set_irq_enables(uart1,true,false);
 hcd_init();nextAttach=0;
 int lastSpeed=-1;
 printf("USB host initialized; waiting for full-speed device\n");
 for(;;){
  uint64_t now=time_us_64();
  const auto speed=hcd_port_speed();
  if(int(speed)!=lastSpeed){
   lastSpeed=int(speed);
   printf("USB port speed=%d SIE=%08lx\n",lastSpeed,(unsigned long)hcd_status_raw());
  }
  if(speed!=HCD_SPEED_FULL){
   if(mounted){stop(0x15);mounted=false;cleanup=80;terminateSysex=false;}
   if(speed==HCD_SPEED_NONE){
    if(attached){attached=false;hcd_init();}
    nextAttach=0;
   }else if(!attached)nextAttach=0;
  }else if(!mounted&&!attached){
   // Match standalone test: wait from first full-speed detection, not last absence.
   if(!nextAttach){nextAttach=now+150000;printf("USB full-speed detected; settling 150ms\n");}
   else if(now>=nextAttach){
    attached=true;printf("USB resetting bus\n");hcd_bus_reset();mounted=otg_enumerate();
    if(mounted){status=0x11;cleanup=80;gentleCleanup=false;readyAt=time_us_64()+500000;pacer.reset();printf("USB configured; 500ms settle, no startup MIDI burst\n");}
    else{nextAttach=UINT64_MAX;printf("Enumeration failed; unplug/replug\n");}
   }
  }
  if(lost){++uartFaults;uint32_t i=save_and_disable_interrupts();tail=head;lost=false;restore_interrupts(i);printf("UART1 RX error/overrun; count=%lu\n",(unsigned long)uartFaults);stop(0x15);}
  for(unsigned i=0;i<32;++i){int b=readHost();if(b<0)break;hostByte(uint8_t(b));}
  now=time_us_64();
  if((playing||upload.phase!=Upload::Idle)&&now-lastRx>3000000)stop(0x17);
  if(liveDiscard&&now-lastRx>10000000)liveDiscard=false;
  if(live&&now-lastRx>10000000){stop(0x17);liveDiscard=false;}
  // One paced packet per pass; serial commands can run between transfers.
  // Closing an empty live session must also work without a mounted device.
  if(liveClosing&&!liveQueue.front()&&!ready())stop(0x11);
  playback();
  now=time_us_64();
  // UART0 diagnostic output can block. Defer periodic and stop logs until
  // idle, after note cleanup; never print a long status line during music.
  if(!playing&&!live&&!liveDiscard&&upload.phase==Upload::Idle&&(cleanup==80||!ready())&&
     (reportPending||now-lastReport>=2000000)){
   if(reportPending){
    const uint64_t p95=timing.p95UpperUs();
    printf("STOP %02x samples=%llu late10ms=%llu maxUs=%llu p95UpperUs=%llu usbMaxUs=%llu rxPeak=%u livePeak=%u liveOverflow=%lu bins=%llu,%llu,%llu,%llu,%llu\n",
     unsigned(status),(unsigned long long)timing.samples,(unsigned long long)timing.over10ms,
     (unsigned long long)timing.maxUs,(unsigned long long)p95,(unsigned long long)usbMaxUs,
     unsigned(rxPeak),unsigned(liveQueue.peak),(unsigned long)liveOverflow,
     (unsigned long long)timing.bins[0],(unsigned long long)timing.bins[1],
     (unsigned long long)timing.bins[2],(unsigned long long)timing.bins[3],(unsigned long long)timing.bins[4]);
    reportPending=false;
   }
   lastReport=now;
   printf("USB=%u state=%02x used=%lu events=%lu late=%lu skipped=%lu packets=%lu errors=%lu cleanup=%u ready=%u uartRx=%lu handshakes=%lu uartFault=%lu speed=%d SIE=%08lx\n",unsigned(mounted),unsigned(status),(unsigned long)upload.used,(unsigned long)events,(unsigned long)late,(unsigned long)skipped,(unsigned long)otg_packets(),(unsigned long)otg_failures(),cleanup,unsigned(ready()),(unsigned long)hostBytes,(unsigned long)handshakes,(unsigned long)uartFaults,int(hcd_port_speed()),(unsigned long)hcd_status_raw());
  }
  gpio_put(PICO_DEFAULT_LED_PIN,ready()&&cleanup==80&&!liveClosing&&!liveDiscard ? true : !attached && ((now/250000)&1));
 }
}
