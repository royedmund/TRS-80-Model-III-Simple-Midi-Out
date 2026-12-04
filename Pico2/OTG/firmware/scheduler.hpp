#pragma once
#include <cstdint>
#include <cstddef>

// Single-core fixed FIFO. No allocation, no silent overwrite.
struct MidiPacket {
 uint8_t cin=0,a=0,b=0,c=0;
 uint64_t due=0;
};
template<size_t N> struct PacketQueue {
 static_assert(N>0,"queue must not be empty");
 MidiPacket items[N]{};
 size_t read=0,used=0,peak=0;
 void clear(){read=used=0;}
 void reset(){clear();peak=0;}
 bool push(const MidiPacket& p){
  if(used==N)return false;
  items[(read+used)%N]=p;++used;if(used>peak)peak=used;return true;
 }
 const MidiPacket* front()const{return used?&items[read]:nullptr;}
 void pop(){if(used){read=(read+1)%N;--used;}}
};

// Conservative DIN adapter pacing: retain the existing 1 ms gap AFTER
// completion. Caller services other work instead of sleeping until ready.
struct MidiPacer {
 uint64_t next=0;
 bool ready(uint64_t now)const{return now>=next;}
 void sent(uint64_t complete){next=complete+1000;}
 void reset(){next=0;}
};

// Cumulative dispatch lateness in microseconds, not audible output time.
// Bins: <=1, <=2, <=5, <=10, >10 ms. No floating point in hot path.
struct TimingStats {
 uint64_t samples=0,maxUs=0,over10ms=0;
 uint64_t bins[5]{};
 void observe(uint64_t due,uint64_t actual){
  const uint64_t d=actual>=due?actual-due:0;
  ++samples;if(d>maxUs)maxUs=d;
  const unsigned bin=d<=1000?0:d<=2000?1:d<=5000?2:d<=10000?3:4;
  ++bins[bin];if(bin==4)++over10ms;
 }
 // Returns inclusive upper bound in us for p95; UINT64_MAX means >10ms.
 uint64_t p95UpperUs()const{
  if(!samples)return 0;
  const uint64_t rank=samples-samples/20;
  uint64_t sum=0;const uint64_t limits[]={1000,2000,5000,10000,UINT64_MAX};
  for(unsigned i=0;i<5;++i){sum+=bins[i];if(sum>=rank)return limits[i];}
  return UINT64_MAX;
 }
};
