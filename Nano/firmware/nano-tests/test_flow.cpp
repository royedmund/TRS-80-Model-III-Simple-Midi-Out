#include "../GMIDI_NANO/flow.hpp"
#include <cassert>
#include <iostream>
int main(){
 FlowGate g;
 assert(!g.update(0,0,0,false,false));
 assert(g.update(192,0,0,true,false));
 assert(g.update(65,0,0,true,false));
 assert(!g.update(64,0,0,true,false));
 assert(g.update(0,256,2,false,false));
 assert(g.update(0,129,2,false,false));
 assert(!g.update(0,128,2,false,false));
 assert(g.update(0,40,6,false,false));
 assert(g.update(0,40,4,false,false));
 assert(!g.update(0,40,3,false,false));
 assert(!g.update(0,400,0,true,false)); // no complete record to drain
 assert(g.update(0,0,0,false,true));
 assert(!g.update(0,0,0,false,false));
 // Stress partial/complete records with bounded arrival and draining.
 unsigned rx=0,q=0,groups=0,partial=0,maxq=0,maxrx=0;
 unsigned sent=0,done=0;
 // 100 full 127-byte frames, tag and length excluded from queue.
 for(unsigned tick=0;tick<200000&&done<100;++tick){
  bool pause=g.update(rx,q,groups,partial!=0,false);
  if(!pause&&sent<12900){++rx;++sent;}
  if(rx){--rx;++partial;if(partial>=3)++q;if(partial==129){++q;++groups;partial=0;}}
  // Drain one whole group only after a group was committed.
  if(tick%180==179&&groups){assert(q>=128);q-=128;--groups;++done;}
  if(q>maxq)maxq=q;if(rx>maxrx)maxrx=rx;
  assert(q<=512&&rx<=255);
 }
 assert(done==100&&sent==12900&&q==0);
 std::cout<<"PASS Nano flow gate thresholds, partial-frame progress and 100-frame stress; peak queue "<<maxq<<"\n";
}
