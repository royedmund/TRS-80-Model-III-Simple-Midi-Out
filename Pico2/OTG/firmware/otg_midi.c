// MIT. Standalone native RP2350 USB MIDI host test, no TinyUSB.
#include <stdio.h>
#include <stdint.h>
#include "pico/stdlib.h"
#include "usb_hcd.h"
#include "midi_desc.h"
#include "otg_midi.h"

static uint8_t cfg[1024];
static midi_config_t midi;
static uint8_t toggle;
static uint32_t packets, failures;
static const uint8_t addr=1;
static void dump(const char *label,const uint8_t *p,unsigned n){
 printf("%s (%u bytes)\n",label,n);
 for(unsigned i=0;i<n;i++){printf("%02x%s",p[i],(i%16==15||i+1==n)?"\n":" ");}
}
static bool control(const char *stage,uint8_t a,const uint8_t setup[8],void *data,uint16_t *n){
 hcd_result_t r=hcd_control_xfer(a,setup,data,n);
 printf("%s result=%d actual=%u SIE=%08lx\n",stage,(int)r,n?*n:0,(unsigned long)hcd_status_raw());
 return r==HCD_OK;
}
static bool desc(uint8_t a,uint8_t type,uint8_t index,void *buf,uint16_t *n){
 uint8_t q[]={0x80,6,index,type,0,0,(uint8_t)*n,(uint8_t)(*n>>8)};
 return control("GET_DESCRIPTOR",a,q,buf,n);
}
bool otg_enumerate(void){
 uint8_t d[18];uint16_t n=8;
 hcd_set_ep0_mps(8);
 if(!desc(0,1,0,d,&n)||n!=8||d[0]!=18||d[1]!=1)return false;
 uint8_t mps=d[7];if(mps!=8&&mps!=16&&mps!=32&&mps!=64)return false;
 hcd_set_ep0_mps(mps);
 uint8_t sa[]={0,5,addr,0,0,0,0,0};
 if(!control("SET_ADDRESS",0,sa,NULL,NULL))return false;
 sleep_ms(10);n=18;
 if(!desc(addr,1,0,d,&n)||n!=18||d[1]!=1)return false;
 dump("Device descriptor",d,n);
 printf("VID=%04x PID=%04x EP0=%u configs=%u\n",d[8]+256u*d[9],d[10]+256u*d[11],mps,d[17]);
 unsigned configs=d[17];
 for(unsigned i=0;i<configs;i++){
  n=9;if(!desc(addr,2,i,cfg,&n)||n!=9||cfg[1]!=2)return false;
  uint16_t size=cfg[2]+256u*cfg[3];
  if(size<9||size>sizeof cfg){printf("Config length unsupported: %u\n",size);continue;}
  n=size;if(!desc(addr,2,i,cfg,&n)||n!=size)return false;
  dump("Configuration descriptor",cfg,n);
  if(!midi_parse_config(cfg,n,&midi))continue;
  printf("MIDI interface=%u OUT=%02x mps=%u cables=%u IN=%02x mps=%u cables=%u\n",midi.interface,midi.out_ep,midi.out_mps,midi.out_cables,midi.in_ep,midi.in_mps,midi.in_cables);
  uint8_t sc[]={0,9,midi.config,0,0,0,0,0};
  if(!control("SET_CONFIGURATION",addr,sc,NULL,NULL))return false;
  toggle=0;return true;
 }
 printf("No supported MIDI 1.0 bulk OUT interface\n");return false;
}
bool otg_send(uint8_t cin,uint8_t a,uint8_t b,uint8_t c,bool verbose){
 uint8_t p[]={cin,a,b,c};uint16_t n=0;uint8_t before=toggle;
 hcd_result_t r=hcd_midi_packet(addr,midi.out_ep,&toggle,p,4,&n,100);
 if(verbose||r!=HCD_OK||n!=4)printf("OUT %02x %02x %02x %02x DATA%u -> result=%d bytes=%u next=%u SIE=%08lx\n",cin,a,b,c,before,(int)r,n,toggle,(unsigned long)hcd_status_raw());
 if(r!=HCD_OK||n!=4){++failures;return false;}++packets;return true;
}

uint32_t otg_packets(void){return packets;}
uint32_t otg_failures(void){return failures;}
