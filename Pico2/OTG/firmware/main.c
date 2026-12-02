#include <stdio.h>
#include "pico/stdlib.h"
#include "usb_hcd.h"
#include "otg_midi.h"
static bool scale(void){
 static const uint8_t notes[]={60,62,64,65,67,69,71,72,71,69,67,65,64,62,60};
 if(!otg_send(0xb,0xb0,120,0,true)||!otg_send(0xc,0xc0,0,0,true))return false;
 sleep_ms(100);
 for(unsigned i=0;i<sizeof notes;i++){
  if(!otg_send(9,0x90,notes[i],90,true))return false;
  sleep_ms(240);
  if(!otg_send(8,0x80,notes[i],0,true))return false;
  sleep_ms(60);
 }
 return true;
}
int main(void){
 stdio_init_all();gpio_init(PICO_DEFAULT_LED_PIN);gpio_set_dir(PICO_DEFAULT_LED_PIN,GPIO_OUT);
 sleep_ms(1000);printf("PICOOTGTEST v0.2 - native RP2350 host, no TinyUSB\n");
 hcd_init();
 for(;;){
  gpio_put(PICO_DEFAULT_LED_PIN,0);
  printf("Waiting for full-speed device\n");
  while(hcd_port_speed()!=HCD_SPEED_FULL){gpio_xor_mask(1u<<PICO_DEFAULT_LED_PIN);sleep_ms(250);}
  sleep_ms(150);
  if(hcd_port_speed()!=HCD_SPEED_FULL)continue;
  hcd_bus_reset();
  if(otg_enumerate()){
   gpio_put(PICO_DEFAULT_LED_PIN,1);sleep_ms(500);
   bool ok=scale();printf("Scale %s; acknowledged packets=%lu errors=%lu\n",ok?"complete":"failed",(unsigned long)otg_packets(),(unsigned long)otg_failures());
  }else printf("Enumeration failed\n");
  // No blind retries after ambiguous transfer failures. Unplug/replug or power-cycle.
  printf("Unplug USB MIDI device to repeat test\n");
  while(hcd_port_speed()!=HCD_SPEED_NONE)sleep_ms(100);
  hcd_init();
 }
}
