#pragma once
// Dedicated USART1 RX-only driver, original MIT implementation.
// Do not reference Arduino Serial1: the AVR core links its vector only
// when that port is used. Serial2 remains Arduino HardwareSerial.
#include <Arduino.h>
#include <avr/interrupt.h>
#include <util/atomic.h>
#include "rx_ring.hpp"
static RxRing hostRx;
static inline void pauseHost(bool pause){
 if(pause)PORTA|=_BV(PA0);else PORTA&=uint8_t(~_BV(PA0)); // D22
}
ISR(USART1_RX_vect){
 const uint8_t flags=UCSR1A; // read error bits before UDR
 const uint8_t b=UDR1;
 if(flags&(_BV(FE1)|_BV(DOR1)|_BV(UPE1)))hostRx.fault=true;
 else hostRx.push(b);
 if(hostRx.fault||hostRx.used()>=RxRing::HIGH)pauseHost(true);
}
static unsigned rxAvailable(){unsigned n;ATOMIC_BLOCK(ATOMIC_RESTORESTATE){n=hostRx.used();}return n;}
static int rxRead(){int b;ATOMIC_BLOCK(ATOMIC_RESTORESTATE){b=hostRx.pop();}return b;}
static bool rxOverflow(){
 bool bad;
 ATOMIC_BLOCK(ATOMIC_RESTORESTATE){
  bad=hostRx.fault;if(bad){pauseHost(true);hostRx.clear();}
 }
 return bad;
}
static void rxDiscard(){ATOMIC_BLOCK(ATOMIC_RESTORESTATE){hostRx.clear();}}
static void rxBegin(){
 // Normal 16x sampling: exact enough at 9600/19200 on 16 MHz AVR.
 constexpr uint16_t divisor=(F_CPU+8UL*HOST_BAUD)/(16UL*HOST_BAUD)-1;
 UCSR1B=0;UCSR1A=0;UBRR1H=uint8_t(divisor>>8);UBRR1L=uint8_t(divisor);
 UCSR1C=_BV(UCSZ11)|_BV(UCSZ10); // asynchronous 8N1
 UCSR1B=_BV(RXEN1)|_BV(RXCIE1); // RX only, D18 remains disconnected
}
