#pragma once
#include <stdint.h>
// ISR producer, foreground consumer. Caller masks interrupts around
// foreground operations because head/tail are 16-bit on AVR.
struct RxRing {
 static constexpr uint16_t CAP=1024,MASK=CAP-1,HIGH=768,LOW=256;
 volatile uint16_t head=0,tail=0;
 volatile bool fault=false;
 uint8_t data[CAP];
 uint16_t used() const {return (head-tail)&MASK;}
 void push(uint8_t b){
  if(fault)return;
  const uint16_t n=(head+1)&MASK;
  if(n==tail){fault=true;return;}
  data[head]=b;head=n;
 }
 int pop(){if(head==tail)return -1;uint8_t b=data[tail];tail=(tail+1)&MASK;return b;}
 void clear(){tail=head;fault=false;}
};
