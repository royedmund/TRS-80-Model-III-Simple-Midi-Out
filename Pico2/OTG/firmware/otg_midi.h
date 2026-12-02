#pragma once
#include <stdint.h>
#include <stdbool.h>
#ifdef __cplusplus
extern "C" {
#endif
bool otg_enumerate(void);
bool otg_send(uint8_t cin,uint8_t a,uint8_t b,uint8_t c,bool verbose);
uint32_t otg_packets(void);
uint32_t otg_failures(void);
#ifdef __cplusplus
}
#endif
