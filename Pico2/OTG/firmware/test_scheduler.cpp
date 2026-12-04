#include "scheduler.hpp"
#include <cassert>
#include <cstdio>
int main(){
 PacketQueue<3> q;
 assert(!q.front());q.pop();
 assert(q.push({9,0x90,60,80,100}));
 assert(q.push({9,0x90,61,80,100}));
 assert(q.push({8,0x80,60,0,200}));
 assert(!q.push({8,0x80,61,0,200}));
 assert(q.used==3&&q.peak==3&&q.front()->b==60);
 q.pop();assert(q.push({8,0x80,61,0,200}));
 assert(q.front()->b==61);q.pop();assert(q.front()->a==0x80&&q.front()->b==60);
 q.pop();assert(q.front()->b==61&&q.front()->due==200);q.pop();assert(!q.front());
 q.clear();assert(q.peak==3);q.reset();assert(q.peak==0);
 MidiPacer p;assert(p.ready(0));p.sent(1234);assert(!p.ready(2233));assert(p.ready(2234));p.reset();assert(p.ready(0));
 TimingStats t;assert(t.p95UpperUs()==0);
 for(int i=0;i<19;++i)t.observe(100,1100);
 t.observe(100,10200);assert(t.samples==20&&t.over10ms==1&&t.maxUs==10100);
 assert(t.p95UpperUs()==1000);t.observe(100,10200);assert(t.p95UpperUs()==UINT64_MAX);
 TimingStats s;s.observe(10,0);s.observe(0,1001);s.observe(0,2001);s.observe(0,5001);s.observe(0,10001);
 for(auto count:s.bins)assert(count==1);
 std::puts("scheduler FIFO, pacing and timing histogram tests passed");
}
