#include "driverlib.h"
#include "device.h"

#include "c2000GPIO.h"
#include "console.h"

void main(void)
{
    /* Clocks (200 MHz), flash wait states, peripheral clocks. */
    Device_init();
    Device_initGPIO();

    /* Interrupt controller with TI's default handlers. Register your own with
     * Interrupt_register() before EINT. */
    Interrupt_initModule();
    Interrupt_initVectorTable();

    console_initialize();
    console_printf("\r\nC2000 C template: LED blink\r\n");
    my_led_initialize();

    EINT;   /* enable interrupts */
    ERTM;   /* let the debugger access memory while the CPU runs */

    while (1)
    {
        my_led_blink(1, 1, 500);
        my_led_blink(2, 1, 500);
    }
}
