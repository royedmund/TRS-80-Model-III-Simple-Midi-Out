// MIT. Live MIDI byte decoder; no hardware dependencies.
// F4 closes a live session, intercepted by caller. Only channel voice and
// complete universal GM1/GM2 System On SysEx are forwarded.
#pragma once
#include <cstdint>
struct LiveMidi {
 uint8_t running=0, count=0, data[2]{}, sx[6]{}, used=0;
 bool sysex=false, overflow=false;
 void reset(){running=count=used=0;sysex=overflow=false;}
 template<class Send> bool byte(uint8_t b,Send send){
  if(b>=0xf8){return true;} // realtime ignored, including FE keepalive
  if(sysex){
   if(b==0xf7){
    bool valid=!overflow&&used==5&&sx[1]==0x7e&&sx[2]<=0x7f&&sx[3]==9&&(sx[4]==1||sx[4]==3);
    sysex=false;used=0;overflow=false;
    if(valid)return send(4,sx[0],sx[1],sx[2])&&send(7,sx[3],sx[4],0xf7);
    return true;
   }
   if(b<128){if(used<5)sx[used++]=b;else overflow=true;return true;}
   sysex=false;used=0;overflow=false;
  }
  if(b&128){
   count=0;
   if(b==0xf0){running=0;sysex=true;used=1;sx[0]=b;overflow=false;}
   else running=b<0xf0?b:0;
   return true;
  }
  if(!running)return true;
  data[count++]=b;
  uint8_t cin=running>>4;
  unsigned n=(cin==12||cin==13)?1:2;
  if(count<n)return true;
  count=0;return send(cin,running,data[0],n==2?data[1]:0);
 }
};
