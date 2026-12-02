// GMIDI ESP32 v2.0.1: transparent, one-way, no handshake.
#include <Arduino.h>
#include <driver/uart.h>
#include <freertos/FreeRTOS.h>
#include <freertos/task.h>
#include <freertos/queue.h>
#include <atomic>
#include <esp_err.h>
#ifndef HOST_BAUD
#define HOST_BAUD 9600
#endif
static_assert(HOST_BAUD==9600 || HOST_BAUD==19200, "Match MIDIPLAY baud");
constexpr uart_port_t HOST=UART_NUM_1, MIDI=UART_NUM_2;
constexpr int HOST_RX_PIN=34, MIDI_TX_PIN=25, RX_BYTES=16384, TX_BYTES=4096;
static QueueHandle_t events;
static std::atomic<uint32_t> received{0}, queued{0}, fifoFull{0},
    ringFull{0}, framing{0}, parity{0}, breaks{0}, txErrors{0};
static void eventTask(void*) {
  uart_event_t e;
  for (;;) {
    if(xQueueReceive(events,&e,portMAX_DELAY)!=pdTRUE) continue;
    switch(e.type) {
      case UART_FIFO_OVF: ++fifoFull; break;
      case UART_BUFFER_FULL: ++ringFull; break;
      case UART_FRAME_ERR: ++framing; break;
      case UART_PARITY_ERR: ++parity; break;
      case UART_BREAK: ++breaks; break;
      default: break; // RX task drains ring independently of event notifications.
    }
    // Never flush RX on error: retain all surviving bytes.
  }
}
static void bridgeTask(void*) {
  uint8_t bytes[256];
  for (;;) {
    // Wake on first available byte, not on a full 256-byte batch.
    int n=uart_read_bytes(HOST,bytes,1,portMAX_DELAY);
    if(n<=0) continue;
    size_t pending=0;
    if(uart_get_buffered_data_len(HOST,&pending)==ESP_OK && pending) {
      int more=uart_read_bytes(HOST,bytes+1,min(pending,sizeof(bytes)-1),0);
      if(more>0) n+=more;
    }
    received.fetch_add(n);
    // Interrupt-driven TX ring decouples physical MIDI transmission.
    int offset=0;
    while(offset<n) {
      int sent=uart_write_bytes(MIDI,bytes+offset,n-offset);
      if(sent<=0) { ++txErrors; vTaskDelay(1); continue; }
      offset+=sent;
      queued.fetch_add(sent);
    }
  }
}
static uart_config_t config(int baud) {
  uart_config_t c={};
  c.baud_rate=baud;
  c.data_bits=UART_DATA_8_BITS;
  c.parity=UART_PARITY_DISABLE;
  c.stop_bits=UART_STOP_BITS_1;
  c.flow_ctrl=UART_HW_FLOWCTRL_DISABLE;
  c.source_clk=UART_SCLK_DEFAULT;
  return c;
}
void setup() {
  Serial.begin(115200);
  digitalWrite(MIDI_TX_PIN,LOW); pinMode(MIDI_TX_PIN,OUTPUT);
  auto midi=config(31250);
  ESP_ERROR_CHECK(uart_param_config(MIDI,&midi));
  ESP_ERROR_CHECK(uart_set_pin(MIDI,MIDI_TX_PIN,UART_PIN_NO_CHANGE,UART_PIN_NO_CHANGE,UART_PIN_NO_CHANGE));
  ESP_ERROR_CHECK(uart_set_line_inverse(MIDI,UART_SIGNAL_TXD_INV));
  ESP_ERROR_CHECK(uart_driver_install(MIDI,0,TX_BYTES,0,nullptr,0));
  auto host=config(HOST_BAUD);
  ESP_ERROR_CHECK(uart_param_config(HOST,&host));
  ESP_ERROR_CHECK(uart_set_pin(HOST,UART_PIN_NO_CHANGE,HOST_RX_PIN,UART_PIN_NO_CHANGE,UART_PIN_NO_CHANGE));
  ESP_ERROR_CHECK(uart_driver_install(HOST,RX_BYTES,0,256,&events,0));
  ESP_ERROR_CHECK(uart_set_rx_full_threshold(HOST,16));
  ESP_ERROR_CHECK(uart_set_rx_timeout(HOST,2));
  if(xTaskCreate(eventTask,"uart-events",3072,nullptr,4,nullptr)!=pdPASS ||
     xTaskCreate(bridgeTask,"midi-bridge",4096,nullptr,configMAX_PRIORITIES-3,nullptr)!=pdPASS)
    abort();
  Serial.printf("GMIDI ESP32 v2.0.1 | RX %d | MIDI 31250 | no flow control\n",HOST_BAUD);
}
void loop() {
  delay(5000);
  size_t backlog=0;
  uart_get_buffered_data_len(HOST,&backlog);
  Serial.printf("RX=%lu TXqueued=%lu RXpending=%u FIFO_OVF=%lu RING_FULL=%lu FRAME=%lu PARITY=%lu BREAK=%lu TXerr=%lu\n",
    (unsigned long)received.load(),(unsigned long)queued.load(),(unsigned)backlog,
    (unsigned long)fifoFull.load(),(unsigned long)ringFull.load(),
    (unsigned long)framing.load(),(unsigned long)parity.load(),(unsigned long)breaks.load(),
    (unsigned long)txErrors.load());
}
