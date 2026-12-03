// MIT. MIDI activity, not audio level. Header-only, independent of SDK.
#pragma once
#include <cstdint>
#include <cstring>
struct VisualActivity {
 uint8_t held[16][128]{}, peak[16]{}, peakNote[16]{};
 void clear(){std::memset(held,0,sizeof held);std::memset(peak,0,sizeof peak);std::memset(peakNote,255,sizeof peakNote);}
 void observe(uint8_t status,uint8_t a,uint8_t b){
  if(status<0x80||status>=0xf0||a>=128||b>=128)return;
  unsigned c=status&15;
  switch(status&0xf0){
   case 0x90:
    held[c][a]=b;
    if(b&&b>=peak[c]){peak[c]=b;peakNote[c]=a;}
    break;
   case 0x80: held[c][a]=0;break;
   case 0xb0:
    if(a==120||a>=123){std::memset(held[c],0,sizeof held[c]);peak[c]=0;peakNote[c]=255;}
    break;
  }
 }
 void snapshot(uint8_t (&out)[32]){
  for(unsigned c=0;c<16;++c){
   uint8_t v=peak[c],n=v?peakNote[c]:255;
   for(unsigned k=0;k<128;++k)if(held[c][k]>v){v=held[c][k];n=uint8_t(k);}
   out[2*c]=v;out[2*c+1]=n;peak[c]=0;peakNote[c]=255;
  }
 }
};
