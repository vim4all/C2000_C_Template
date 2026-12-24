# Toolchain file: TI C2000 compiler (cl2000) for the F2837xD's C28x core.
# CGT_ROOT comes from the environment (dev container, tools/env.sh).

set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_SYSTEM_PROCESSOR c28x)

if(NOT DEFINED ENV{CGT_ROOT})
    message(FATAL_ERROR "CGT_ROOT is not set: build with ./run_build.sh")
endif()
set(CGT_ROOT "$ENV{CGT_ROOT}")

set(CMAKE_C_COMPILER   "${CGT_ROOT}/bin/cl2000")
set(CMAKE_ASM_COMPILER "${CGT_ROOT}/bin/cl2000")
set(CMAKE_AR           "${CGT_ROOT}/bin/ar2000" CACHE FILEPATH "")

# No bare-metal executable can link before the linker command file is known.
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)

# Core, FPU, trigonometric unit, VCU and CLA of the F28379D; ELF output.
set(C28X_FLAGS "-v28 -ml -mt --float_support=fpu32 --tmu_support=tmu0 --vcu_support=vcu2 --cla_support=cla1 --abi=eabi")
set(CMAKE_C_FLAGS_INIT   "${C28X_FLAGS}")
set(CMAKE_ASM_FLAGS_INIT "${C28X_FLAGS}")

# -g in Release too: it doesn't change the code, and the debugger needs it.
set(CMAKE_C_FLAGS_DEBUG   "--opt_level=off -g" CACHE STRING "")
set(CMAKE_C_FLAGS_RELEASE "-O2 --opt_for_speed=2 -g" CACHE STRING "")

set(CMAKE_EXECUTABLE_SUFFIX_C ".out")
set(CMAKE_EXECUTABLE_SUFFIX_ASM ".out")
