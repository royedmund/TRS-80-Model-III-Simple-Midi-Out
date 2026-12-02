#include <assert.h>
#include <stdio.h>
#include "midi_desc.h"
int main(void){
 uint8_t d[]={9,2,41,0,1,1,0,0x80,50,9,4,0,0,2,1,3,0,0,
  7,5,1,2,64,0,0,5,0x25,1,1,1,
  7,5,0x81,2,64,0,0,5,0x25,1,1,2};
 d[2]=sizeof d; midi_config_t c;
 assert(midi_parse_config(d,sizeof d,&c));
 assert(c.out_ep==1&&c.in_ep==0x81&&c.out_cables==1&&c.in_cables==1);
 assert(!midi_parse_config(d,sizeof d-1,&c));
 d[18]=0;assert(!midi_parse_config(d,sizeof d,&c));d[18]=7;
 d[15]=2;assert(!midi_parse_config(d,sizeof d,&c));d[15]=3;
 d[28]=0;assert(!midi_parse_config(d,sizeof d,&c));
 puts("MIDI descriptor tests passed");return 0;
}
