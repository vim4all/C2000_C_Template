#ifndef CONSOLE_H
#define CONSOLE_H

/* Text console on SCIA, 115200 8N1. On the LaunchPad it reaches the PC through
 * the XDS100v2's UART.
 *
 * Not printf(): TI's runtime sends stdout to the debugger, not to a UART. */

void console_initialize(void);

/* Blocking. Up to 127 characters per call, the rest is cut off. */
void console_printf(const char *format, ...);

#endif // CONSOLE_H
