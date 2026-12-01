// Raw MIDI bridge for NodeMCU-32S. TRS-80 owns musical timing.
#include <Arduino.h>
#include <driver/uart.h>
HardwareSerial &Host=Serial1, &Midi=Serial2;
constexpr int RX=34, RTS=26, TX=25;
bool manualPause=false, pressure=false;
void setup(){
  digitalWrite(RTS,HIGH); pinMode(RTS,OUTPUT);
  digitalWrite(TX,LOW); pinMode(TX,OUTPUT);
  Serial.begin(115200);
  Host.setRxBufferSize(1024);
  Host.begin(9600,SERIAL_8N1,RX,17);
  uart_set_hw_flow_ctrl(UART_NUM_1,UART_HW_FLOWCTRL_DISABLE,0);
  Midi.setTxBufferSize(0);
  Midi.begin(31250,SERIAL_8N1,-1,TX,true);
  digitalWrite(RTS,LOW);
}
void loop(){
  while(Serial.available()){
    int c=Serial.read();
    if(c=='P'||c=='p') manualPause=true;
    if(c=='R'||c=='r') manualPause=false;
  }
  int n=Host.available();
  if(n>=768) pressure=true;
  if(n<=256) pressure=false;
  digitalWrite(RTS,(manualPause||pressure)?HIGH:LOW);
  while(Host.available() && Midi.availableForWrite()>0)
    Midi.write(uint8_t(Host.read()));
  delay(1);
}
