#ifndef C2000GPIO_H
#define C2000GPIO_H

#include <stdint.h>

/* LaunchPad LEDs: LED1 = GPIO31, LED2 = GPIO34. The
 * pins come from device.h (DEVICE_GPIO_PIN_LED1/2). */

void my_led_initialize(void);
void my_led_blink(uint16_t led_num, uint16_t amount, uint16_t delay_ms);
void my_led_set(uint16_t led_num, int level);

#endif // C2000GPIO_H
