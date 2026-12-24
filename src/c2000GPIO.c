#include "c2000GPIO.h"

#include "driverlib.h"
#include "device.h"
#include "console.h"

/* The LaunchPad's LEDs are active low: they light when the pin is 0. */
#define LED_ON  0U
#define LED_OFF 1U

static void led_pin_init(uint32_t pin)
{
    GPIO_setPadConfig(pin, GPIO_PIN_TYPE_STD);
    GPIO_writePin(pin, LED_OFF);
    GPIO_setDirectionMode(pin, GPIO_DIR_MODE_OUT);
}

/* DEVICE_DELAY_US() computes in floating point: with a constant the compiler
 * does it, with a variable the CPU would, in slow 64-bit doubles. */
static void delay_ms_loop(uint16_t ms)
{
    while (ms--) DEVICE_DELAY_US(1000);
}

void my_led_initialize(void)
{
    led_pin_init(DEVICE_GPIO_PIN_LED1);
    led_pin_init(DEVICE_GPIO_PIN_LED2);
    console_printf("[c2000GPIO] LEDs initialised on GPIO%u and GPIO%u\r\n",
                   DEVICE_GPIO_PIN_LED1, DEVICE_GPIO_PIN_LED2);
}

void my_led_set(uint16_t led_num, int level)
{
    uint32_t value = level ? LED_ON : LED_OFF;
    if (led_num == 1)      GPIO_writePin(DEVICE_GPIO_PIN_LED1, value);
    else if (led_num == 2) GPIO_writePin(DEVICE_GPIO_PIN_LED2, value);
}

void my_led_blink(uint16_t led_num, uint16_t amount, uint16_t delay_ms)
{
    uint16_t i;

    if (led_num != 1 && led_num != 2) return;
    for (i = 0; i < amount; i++) {
        my_led_set(led_num, 1);
        delay_ms_loop(delay_ms);
        my_led_set(led_num, 0);
        delay_ms_loop(delay_ms);
    }
}
