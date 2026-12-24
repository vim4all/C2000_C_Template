/* For the VS Code editor only (.vscode/c_cpp_properties.json), never compiled:
 * what cl2000 predefines and IntelliSense doesn't know. */
#define __TMS320C2000__ 1
#define __TMS320C28XX__ 1
#define __TMS320C28XX_FPU32__ 1
#define __TMS320C28XX_TMU__ 1
#define __TI_EABI__ 1
#define __TI_COMPILER_VERSION__ 22006001
#define __interrupt
#define __cregister
#define interrupt
#define cregister
#define __SIZE_T_TYPE__ unsigned long
#define __PTRDIFF_T_TYPE__ long
#define __WCHAR_T_TYPE__ unsigned int
#define __byte(array, index) ((array)[index])
#define __byte_peripheral_32(address) (*(address))
