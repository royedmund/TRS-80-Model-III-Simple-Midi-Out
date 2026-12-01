// Experimental ESP32 port of the existing native PICOFILE protocol. MIT.
#include <Arduino.h>
#include <esp_timer.h>
#include <driver/uart.h>
#include <esp_heap_caps.h>
#include <atomic>
#include "config.hpp"
#include "wired_midi.hpp"
#include "upload.hpp"
#include <initializer_list>
HardwareSerial &Host=Serial1, &Midi=Serial2;
static WiredTransport transport(Midi);
static midi::MidiInterface<WiredTransport,WiredSettings> midiOut(transport);
static uint64_t time_us_64(){return esp_timer_get_time();}
static void pauseHost(bool pause){digitalWrite(HOST_RTS,pause?HIGH:LOW);}
static std::atomic<bool> lost{false};
// Allocate after UART setup, leaving internal heap headroom. PSRAM optional.
static uint8_t* file=nullptr;
static Upload upload(nullptr,0);
static uint32_t allocateArena(){
 if(psramFound()){file=(uint8_t*)heap_caps_malloc(FileCap,MALLOC_CAP_SPIRAM|MALLOC_CAP_8BIT);if(file)return FileCap;}
 for(uint32_t n=FileCap;n>=32768;n-=16384){
  if(heap_caps_get_free_size(MALLOC_CAP_INTERNAL|MALLOC_CAP_8BIT)<n+32768)continue;
  file=(uint8_t*)heap_caps_malloc(n,MALLOC_CAP_INTERNAL|MALLOC_CAP_8BIT);if(file)return n;
 }
 return 0;
}
static Smf smf;
static SmfTime songTime;
static Smf::Event ev;
static uint64_t startAt=0,lastRx=0;
static uint8_t status=0x11;
static bool playing=false,have=false,clockStarted=false;
static uint64_t nextPulse=0;
static unsigned txPos=0;
static uint8_t running=0;
static uint64_t midiNext=0;
// Pace bytes at the physical wire rate; avoid assuming FIFO capacity.
static bool midiReady(uint64_t now){return now>=midiNext&&Midi.availableForWrite()>0;}
static void musicByte(uint8_t b,uint64_t now){Midi.write(b);midiNext=now+320;}

static void reply(uint8_t b){Host.write(b);}
// Bounded blocking cleanup only at EOF/cancel/fault; no GM remap.
// Terminate partial SysEx before channel cleanup.
static void silence(){
 // Finish already queued bytes, then explicit status for each channel.
 Midi.flush();
 running=0;
 if(have&&ev.status==0xf0&&txPos)Midi.write(uint8_t(0xf7));
 for(unsigned ch=0;ch<16;++ch)for(uint8_t c:{uint8_t(120),uint8_t(64),uint8_t(66),uint8_t(67),uint8_t(123)}){
  midiOut.sendControlChange(c,0,ch+1);}
}
// Preserve terminal status for later host polling; stop even on cable loss.
static void stopSong(uint8_t s){playing=false;upload.reset();if(clockStarted){Midi.write(uint8_t(0xfc));clockStarted=false;}silence();have=false;status=s;}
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
 if(!clockStarted){if(now+2000<startAt||!midiReady(now))return;musicByte(0xfa,now);clockStarted=true;return;}
 // Only insert realtime clock between complete MIDI messages; native DIN
 // serialization still limits dense passages. Fractional PPQN supported.
 if(!txPos&&nextPulse<=ev.tick*24){
  if(!songTime.advance(nextPulse)){stopSong(0x15);return;}
  if(now<startAt||now-startAt<songTime.us||!midiReady(now))return;
  musicByte(0xf8,now);nextPulse+=smf.ppqn;return;
 }
 if(!songTime.advance(ev.tick*24)){stopSong(0x15);return;}
 if(now<startAt||now-startAt<songTime.us)return;
 if(ev.status==0xff){if(ev.meta==0x51)songTime.tempo=Smf::be(ev.body,3);have=false;return;}
 if(ev.status>=0xf0&&!allowed(ev)){have=false;return;}
 if(!midiReady(now))return;
 // Channel running status saves DIN bandwidth; realtime does not clear it.
 if(!txPos&&ev.status<0xf0&&ev.status==running)txPos=1;
 uint8_t b=txPos==0?ev.status:ev.status<0xf0?(txPos==1?ev.a:ev.b):ev.body[txPos-1];
 if(!txPos)running=ev.status<0xf0?ev.status:0;
 musicByte(b,now);++txPos;
 if(txPos==1+(ev.status<0xf0?ev.n:ev.len)){
  if(ev.status==0xf0&&ev.len==5&&ev.body[0]==0x7e&&ev.body[2]==9)startAt+=50000;
  have=false;
 }
}

void setup(){
 digitalWrite(HOST_RTS,HIGH);pinMode(HOST_RTS,OUTPUT);
 Host.setRxBufferSize(4096);
 Host.begin(HOST_BAUD,SERIAL_8N1,HOST_RX,HOST_TX);
 // MAX3232 inverts asserted RS-232 control signals to active-low logic.
 // CTS gates UART1 transmission in hardware. RTS remains software-controlled
 // so the application can pause uploads during validation and buffer pressure.
 if (uart_set_pin(UART_NUM_1, UART_PIN_NO_CHANGE, UART_PIN_NO_CHANGE,
                  UART_PIN_NO_CHANGE, HOST_CTS) != ESP_OK ||
     uart_set_hw_flow_ctrl(UART_NUM_1, UART_HW_FLOWCTRL_CTS, 0) != ESP_OK) {
  Serial.begin(115200); Serial.println("UART1 CTS setup failed");
  while(true) delay(1000);
 }
 Host.onReceiveError([](hardwareSerial_error_t e){if(e!=UART_NO_ERROR)lost=true;});
 Midi.setTxBufferSize(0);
 // BC547 sinks loop current when GPIO25 is HIGH; idle must be LOW.
 digitalWrite(MIDI_TX,LOW);pinMode(MIDI_TX,OUTPUT);
 Midi.begin(31250,SERIAL_8N1,-1,MIDI_TX,true);
 midiOut.begin(MIDI_CHANNEL_OFF);
 uint32_t cap=allocateArena();upload.configure(file,cap);
 pauseHost(false);
}
void loop(){
 if(lost.exchange(false)){pauseHost(true);while(Host.available())Host.read();
  if(playing)stopSong(0x15);else{upload.reset();status=0x15;}pauseHost(false);}
 if(Host.available()>=3072)pauseHost(true);
 int b=Host.read();uint64_t now=time_us_64();
 if(Host.available()<=1024)pauseHost(false);
  if(b>=0){lastRx=now;
   if(!file){reply(0x17);return;}
   if(playing){if(b==0x18){stopSong(0x12);reply(status);}else if(b==0x3f)reply(status);}
   // Validate the complete file before playing; pause host during validation.
   else if(upload.phase==Upload::Ready&&b==0x50){
    pauseHost(true);
    if(smf.validate(file,upload.size)){songTime={};songTime.ppqn=uint32_t(smf.ppqn)*24;have=false;nextPulse=0;clockStarted=false;running=0;midiNext=0;startAt=time_us_64()+10000;playing=true;status=0x10;}
    else{upload.reset();status=0x15;}pauseHost(false);reply(status);
   }else if(upload.phase==Upload::Idle&&b==0x3f)reply(status);
   else{uint8_t r=upload.byte(uint8_t(b));if(r)reply(r);}
  }
  // Heartbeat is independent of song rests; incomplete uploads also expire.
  if(playing&&now-lastRx>3000000)stopSong(0x17);
  if(!playing&&upload.phase!=Upload::Idle&&now-lastRx>3000000){upload.reset();status=0x17;}

 playback();
 // Stop-and-wait host transfer bounds outstanding input to one block.
 // Yield periodically for the Arduino/FreeRTOS idle task.
 static uint64_t lastYield=0;
 if(now-lastYield>=10000){lastYield=now;delay(1);}
}
