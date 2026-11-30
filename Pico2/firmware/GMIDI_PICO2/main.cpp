/**
 * Legacy burst bridge v1.2; not native-file protocol. MIT.
 * UART0 GP1 RX, GP3 software RTS protects RX and playback queues;
 * UART1 GP4 MIDI OUT. ISR fills ring; foreground owns engine state.
 * No Arduino or software UART dependency.
 */
#include <cstdint>
#include "pico/stdlib.h"
#include "hardware/uart.h"
#include "hardware/irq.h"
#include "hardware/sync.h"
#include "flow.hpp"
#ifndef HOST_BAUD
#define HOST_BAUD 9600UL
#endif
static_assert(HOST_BAUD==9600UL||HOST_BAUD==19200UL,"Match GMIDI baud");
constexpr unsigned RX_CAP=4096, RX_MASK=RX_CAP-1;
static volatile uint8_t rx[RX_CAP];
static volatile unsigned rxHead=0,rxTail=0;
static volatile bool rxLost=false;
static void rxDrainHardware(){
 auto *hw=uart_get_hw(uart0);
 if(hw->rsr&15u){rxLost=true;hw->rsr=0;}
 while(uart_is_readable(uart0)){
  uint32_t word=hw->dr;
  if(word&0xf00u){rxLost=true;continue;}
  unsigned h=rxHead,n=(h+1)&RX_MASK;
  if(n==rxTail){rxLost=true;continue;}
  rx[h]=uint8_t(word);rxHead=n;
 }
}
static void rxIRQ(){rxDrainHardware();}
static int rxRead(){
 uint32_t irq=save_and_disable_interrupts();
 if(rxHead==rxTail)rxDrainHardware();
 int b=-1;
 if(!rxLost&&rxHead!=rxTail){b=rx[rxTail];rxTail=(rxTail+1)&RX_MASK;}
 restore_interrupts(irq);return b;
}
static bool rxOverflow(){
 uint32_t irq=save_and_disable_interrupts();
 rxDrainHardware();bool lost=rxLost;
 if(lost){rxTail=rxHead;rxLost=false;}
 restore_interrupts(irq);return lost;
}
static void rxDiscard(){
 uint32_t irq=save_and_disable_interrupts();
 rxDrainHardware();rxTail=rxHead;rxLost=false;restore_interrupts(irq);
}
// No deep TX FIFO: at most a holding byte plus shift-register byte.
// MIDI service checks writable before each step; reset alone is blocking.
static bool midiReady(){return uart_is_writable(uart1);}
static void midiWrite(uint8_t b){uart_putc_raw(uart1,char(b));}
static void midiFlush(){uart_tx_wait_blocking(uart1);}
static void bridgeDelay(unsigned ms){sleep_ms(ms);}
#include "engine.hpp"
static FlowGate flow;
static void updateFlow(bool resetting=false){
 uint32_t irq=save_and_disable_interrupts();
 unsigned pending=(rxHead-rxTail)&RX_MASK;
 // Fault recovery must allow FE/FC through; queue cleared by fail().
 bool paused=flow.update(pending,count,groups,resetting);
 gpio_put(3,paused); // GP3 HIGH -> negative RS232 CTS (not ready)
 restore_interrupts(irq);
}
int main(){
 // GP3 software RTS; external 10k pull-up holds not-ready at boot.
 gpio_init(3);gpio_put(3,1);gpio_set_dir(3,GPIO_OUT);
 gpio_init(PICO_DEFAULT_LED_PIN);gpio_set_dir(PICO_DEFAULT_LED_PIN,GPIO_OUT);
 gpio_put(PICO_DEFAULT_LED_PIN,0);
 uart_init(uart1,31250);uart_set_format(uart1,8,1,UART_PARITY_NONE);
 uart_set_hw_flow(uart1,false,false);uart_set_fifo_enabled(uart1,false);
 gpio_set_function(4,GPIO_FUNC_UART);
 uart_init(uart0,HOST_BAUD);uart_set_format(uart0,8,1,UART_PARITY_NONE);
 uart_set_hw_flow(uart0,false,false);uart_set_fifo_enabled(uart0,true);
 gpio_set_function(1,GPIO_FUNC_UART);
 rxDiscard();
 irq_set_exclusive_handler(UART0_IRQ,rxIRQ);
 irq_set_enabled(UART0_IRQ,true);
 uart_set_irq_enables(uart0,true,false);
 updateFlow();
 uint8_t old=255;
 while(true){
  if(rxOverflow())fail();
  updateFlow();
  for(unsigned i=0;i<64;++i){
   int b=rxRead();if(b<0)break;
   receive(uint8_t(b),time_us_32());
   if(resetRequested){updateFlow(true);resetTransport();updateFlow();break;}
   if((i&7)==7){service(time_us_32());updateFlow();}
  }
  if(rxOverflow())fail();
  uint32_t now=time_us_32();
  // Intentional pauses must not be interpreted as a lost host. Once
  // RTS resumes, give a full two seconds to receive the next byte.
  if(flow.paused)lastInput=now;
  if((state==STREAM||startPending)&&due(now,lastInput+2000000UL))fail();
  service(now);
  updateFlow();
  uint8_t level=state==FAULT?1:((state==STREAM||state==DRAIN)?((now>>18)&1):0);
  if(level!=old){gpio_put(PICO_DEFAULT_LED_PIN,level);old=level;}
  tight_loop_contents();
 }
}
