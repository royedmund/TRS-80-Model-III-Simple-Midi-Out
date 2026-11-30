/**
 * Native upload state machine, hardware independent, MIT.
 * A6 -> ACK; LE length + BE CRC -> ACK; each 42 block contains
 * min(128, remaining) data bytes + BE CRC. 55 queries arena usage,
 * 18 cancels at a block boundary. PLAY and heartbeat handled by native.cpp.
 * 0 means no reply; CRC rejection discards transaction, no retry window.
 * Caller owns FileCap-byte arena and timeout; validate before playback.
 */
#pragma once
#include <cstdint>
#include <cstddef>
#include "smf.hpp"
// Single-byte responses, stop-and-wait, no unsolicited serial bytes.
// CRC-16/CCITT-FALSE (poly 1021, init FFFF, no reflection).
constexpr uint32_t FileCap=256*1024;
inline uint16_t crc16(uint16_t c,uint8_t b){c^=uint16_t(b)<<8;for(int i=0;i<8;++i)c=(c&0x8000)?uint16_t((c<<1)^0x1021):uint16_t(c<<1);return c;}
struct Upload {
 enum Phase {Idle,Size,SizeHi,SizeLo,Block,Data,CrcHi,CrcLo,Ready};
 Phase phase=Idle;uint8_t*file;uint32_t capacity;uint32_t size=0,used=0;unsigned hdr=0,left=0;
 uint16_t crc=0xffff,received=0;
 explicit Upload(uint8_t*p,uint32_t cap=FileCap):file(p),capacity(cap){}
 void configure(uint8_t*p,uint32_t cap){reset();file=p;capacity=cap;}
 void reset(){phase=Idle;size=used=0;hdr=left=0;crc=0xffff;}
 // 0 means no reply. A6 handshake; 4-byte LE size + BE CRC;
 // B block, up to 128 bytes (last implicit), BE CRC. ACK=06.
 // At block boundary 18 cancel; 50 play only after validation.
 uint8_t byte(uint8_t b){
  switch(phase){
   case Idle:if(b==0xa6){reset();phase=Size;return 6;}return 0;
   case Size:crc=crc16(crc,b);size|=uint32_t(b)<<(8*hdr++);if(hdr==4)phase=SizeHi;return 0;
   case SizeHi:received=uint16_t(b)<<8;phase=SizeLo;return 0;
   case SizeLo:if((received|b)!=crc){reset();return 0x16;}if(size<14||size>capacity){reset();return 0x17;}phase=Block;return 6;
   case Block:if(b==0x55)return uint8_t(0x80+used*100/capacity);if(b==0x18){reset();return 0x12;}if(b!=0x42){reset();return 0x15;}left=(size-used>128)?128:unsigned(size-used);crc=0xffff;phase=Data;return 0;
   case Data:file[used++]=b;crc=crc16(crc,b);if(!--left)phase=CrcHi;return 0;
   case CrcHi:received=uint16_t(b)<<8;phase=CrcLo;return 0;
   case CrcLo:if((received|b)!=crc){reset();return 0x16;}phase=used==size?Ready:Block;return 6;
   case Ready:if(b==0x55)return uint8_t(0x80+used*100/capacity);if(b==0x18){reset();return 0x12;}return 0x15; // main handles PLAY
  }return 0;
 }
};
