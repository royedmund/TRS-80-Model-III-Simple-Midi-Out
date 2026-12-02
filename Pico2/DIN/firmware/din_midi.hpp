// MIT. Nonblocking DIN MIDI output; one producer in main loop.
// PIO FIFO + small bounded byte queue. Complete events accepted atomically.
#pragma once
#include <cstdint>
#include "hardware/pio.h"
#include "hardware/clocks.h"
#include "midi_tx.pio.h"
#include "midi_rx.pio.h"
class DinMidi {
 static constexpr unsigned Pin=10, N=64, Mask=N-1;
 PIO pio=pio0; int sm=-1,rxsm=-1;
 static constexpr unsigned RxPin=11,RN=1024,RM=RN-1;
 uint8_t rq[RN]{};unsigned rh=0,rt=0;uint32_t got=0,dropped=0,framing=0;bool loss=false; unsigned head=0,tail=0;
 uint8_t q[N]{}; uint32_t sent=0;
public:
 bool init(){
  sm=pio_claim_unused_sm(pio,false);
  if(sm<0)return false;
  if(!pio_can_add_program(pio,&midi_tx_program)){pio_sm_unclaim(pio,sm);sm=-1;return false;}
  unsigned offset=pio_add_program(pio,&midi_tx_program);
  pio_gpio_init(pio,Pin);
  pio_sm_config c=midi_tx_program_get_default_config(offset);
  sm_config_set_out_pins(&c,Pin,1);sm_config_set_sideset_pins(&c,Pin);
  sm_config_set_out_shift(&c,true,false,32);
  sm_config_set_fifo_join(&c,PIO_FIFO_JOIN_TX);
  sm_config_set_clkdiv(&c,float(clock_get_hz(clk_sys))/(31250.0f*8));
  pio_sm_init(pio,sm,offset,&c);
  pio_sm_set_pins_with_mask(pio,sm,1u<<Pin,1u<<Pin);
  pio_sm_set_consecutive_pindirs(pio,sm,Pin,1,true);
  pio_sm_set_enabled(pio,sm,true);
  rxsm=pio_claim_unused_sm(pio,false);
  if(rxsm<0||!pio_can_add_program(pio,&midi_rx_program))return false;
  unsigned ro=pio_add_program(pio,&midi_rx_program);
  pio_gpio_init(pio,RxPin);gpio_pull_up(RxPin);
  pio_sm_config rc=midi_rx_program_get_default_config(ro);
  sm_config_set_in_pins(&rc,RxPin);sm_config_set_jmp_pin(&rc,RxPin);
  sm_config_set_in_shift(&rc,true,false,32);
  sm_config_set_fifo_join(&rc,PIO_FIFO_JOIN_RX);
  sm_config_set_clkdiv(&rc,float(clock_get_hz(clk_sys))/(31250.0f*8));
  pio_sm_init(pio,rxsm,ro,&rc);
  pio_sm_set_consecutive_pindirs(pio,rxsm,RxPin,1,false);
  pio_interrupt_clear(pio,0);
  pio_sm_set_enabled(pio,rxsm,true);return true;
 }
 bool ready()const{return sm>=0&&rxsm>=0;}
 unsigned pending()const{return (head-tail)&Mask;}
 uint32_t submitted()const{return sent;}
 uint32_t received()const{return got;}
 uint32_t lost()const{return dropped;}
 uint32_t errors()const{return framing;}
 uint8_t read(uint8_t&v){v=0;if(loss){loss=false;rt=rh;return 2;}if(rt==rh)return 0;v=rq[rt];rt=(rt+1)&RM;return 1;}
 void service(){
  if(!ready())return;
  if(pio_interrupt_get(pio,0)){pio_interrupt_clear(pio,0);++framing;loss=true;}
  // RXSTALL indicates a nonblocking PUSH was discarded due to a full FIFO.
  uint32_t mask=1u<<(PIO_FDEBUG_RXSTALL_LSB+rxsm);
  if(pio->fdebug&mask){pio->fdebug=mask;++dropped;loss=true;}
  while(!pio_sm_is_rx_fifo_empty(pio,rxsm)){
   uint8_t v=uint8_t(pio_sm_get(pio,rxsm)>>24);++got;
   unsigned next=(rh+1)&RM;
   if(next==rt){++dropped;loss=true;}else{rq[rh]=v;rh=next;}
  }
  while(tail!=head&&!pio_sm_is_tx_fifo_full(pio,sm)){
   pio_sm_put(pio,sm,q[tail]);tail=(tail+1)&Mask;++sent;
  }
 }
 bool write(const uint8_t*p){
  static constexpr uint8_t lengths[]={0,0,2,3,3,1,2,3,3,3,3,3,2,2,3,1};
  unsigned n=lengths[p[0]&15];
  if(!ready()||!n||N-1-pending()<n)return false;
  for(unsigned i=0;i<n;++i){q[head]=p[1+i];head=(head+1)&Mask;}
  service();return true;
 }
};
