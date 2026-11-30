/**
 * Read-only SMF Format 0/1 parser (PPQN only), MIT.
 * Track cursors and running status independent; Event body borrows SRAM.
 * Stable lowest-absolute-tick merge, ties by track index. O(tracks) per
 * event, bounded to 64 tracks. validate() walks all events then reopens.
 * No heap, disk access, or physical output in this module.
 */
#pragma once
#include <cstdint>
#include <cstddef>
struct Smf {
 static constexpr unsigned MaxTracks=64;
 struct Track {const uint8_t *p=nullptr,*end=nullptr;uint64_t tick=0;uint8_t run=0;bool live=false;};
 struct Event {uint64_t tick=0;uint8_t status=0,a=0,b=0,n=0,meta=0;const uint8_t *body=nullptr;uint32_t len=0;};
 Track tracks[MaxTracks]{};
 unsigned nt=0;uint16_t ppqn=0,format=0;
 static uint32_t be(const uint8_t*p,unsigned n){uint32_t v=0;while(n--)v=v*256+*p++;return v;}
 static bool tag(const uint8_t*p,const char*s){for(int i=0;i<4;++i)if(p[i]!=uint8_t(s[i]))return false;return true;}
 // At most four bytes; reject unterminated/truncated values.
 static bool vlq(Track&t,uint32_t&v){v=0;for(unsigned i=0;i<4;++i){if(t.p==t.end)return false;uint8_t b=*t.p++;v=v*128+(b&127);if(!(b&128))return true;}return false;}
 static bool prime(Track&t){uint32_t d;if(!vlq(t,d))return false;t.tick+=d;return true;}
 // Validate header and track boundaries before reading events.
 bool open(const uint8_t*p,size_t size){
  nt=0;if(size<14||!tag(p,"MThd"))return false;uint32_t h=be(p+4,4);
  if(h<6||h>size-8)return false;
  format=be(p+8,2);nt=be(p+10,2);ppqn=be(p+12,2);
  if(format>1||!nt||nt>MaxTracks||(format==0&&nt!=1)||!ppqn||(ppqn&0x8000))return false;
  const uint8_t*end=p+size;p+=8+h;
  for(unsigned i=0;i<nt;++i){
   if(size_t(end-p)<8||!tag(p,"MTrk"))return false;
   uint32_t n=be(p+4,4);p+=8;if(!n||n>size_t(end-p))return false;
   tracks[i]={p,p+n,0,0,true};if(!prime(tracks[i]))return false;p+=n;
  }
  while(p!=end)if(*p++)return false; // permit trailing zero padding
  return true;
 }
 // Return 1 event, 0 EOF, -1 invalid. Stable equal-tick order.
 int next(Event&e){
  int k=-1;for(unsigned i=0;i<nt;++i)if(tracks[i].live&&(k<0||tracks[i].tick<tracks[k].tick))k=int(i);
  if(k<0)return 0;
  Track&t=tracks[k];e={};e.tick=t.tick;if(t.p==t.end)return -1;
  uint8_t s=*t.p++;
  // Running status is track-local; metadata/SysEx clear it.
  if(s<128){if(!t.run)return -1;--t.p;s=t.run;}
  e.status=s;
  if(s<0xf0){
   t.run=s;e.n=(s&0xe0)==0xc0?1:2;
   if(size_t(t.end-t.p)<e.n)return -1;
   e.a=*t.p++;if(e.n==2)e.b=*t.p++;
   if((e.a|e.b)&128)return -1;
  }else{
   t.run=0;
   if(s==0xff){if(t.p==t.end)return -1;e.meta=*t.p++;}
   else if(s!=0xf0&&s!=0xf7)return -1;
   if(!vlq(t,e.len)||e.len>size_t(t.end-t.p))return -1;
   e.body=t.p;t.p+=e.len;
   if(s==0xff&&e.meta==0x51&&(e.len!=3||!be(e.body,3)))return -1;
   if(s==0xff&&e.meta==0x2f){if(e.len||t.p!=t.end)return -1;t.live=false;return 1;}
  }
  // Prime next absolute tick; track requires explicit EOT.
  return prime(t)?1:-1;
 }
 bool validate(const uint8_t*p,size_t n){
  if(!open(p,n))return false;
  Event e;int r;while((r=next(e))>0){}return r==0&&open(p,n);
 }
};
// Exact rational tick -> microseconds with carried remainder. Split
// multiplication to keep arbitrary legal VLQs within uint64_t.
// Change tempo after advancing to the tempo event; carry remainder.
// For MIDI Clock use ppqn*24 and event tick*24.
struct SmfTime {
 uint64_t tick=0,us=0,rem=0;uint32_t tempo=500000;uint32_t ppqn=96;
 bool advance(uint64_t t){
  if(t<tick)return false;
  uint64_t d=t-tick,whole=d/ppqn,part=d%ppqn;
  if(whole>(UINT64_MAX-us)/tempo)return false;
  us+=whole*tempo;uint64_t num=part*tempo+rem;
  if(num/ppqn>UINT64_MAX-us)return false;
  us+=num/ppqn;rem=num%ppqn;tick=t;return true;
 }
};
