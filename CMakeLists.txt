cmake_minimum_required(VERSION 3.22)

project(C2000_C_Template C ASM)

set(CMAKE_C_STANDARD 11)
set(CMAKE_EXPORT_COMPILE_COMMANDS TRUE)
message("Build type: " ${CMAKE_BUILD_TYPE})

set(C2000WARE_ROOT "$ENV{C2000WARE_ROOT}")
set(DRIVERLIB "${C2000WARE_ROOT}/driverlib/f2837xd/driverlib")
if(NOT EXISTS "${DRIVERLIB}/gpio.h")
    message(FATAL_ERROR "driverlib not found in C2000WARE_ROOT='${C2000WARE_ROOT}'")
endif()

set(LINKER_CMD "${CMAKE_SOURCE_DIR}/device/2837xD_FLASH_lnk_cpu1.cmd")

add_executable(${PROJECT_NAME}
    # Add user sources here
    src/main.c
    src/c2000GPIO.c
    src/console.c

    # TI's start-up code
    device/device.c
    device/F2837xD_CodeStartBranch.asm
)

target_include_directories(${PROJECT_NAME} PRIVATE
    src
    device
    ${DRIVERLIB}
    ${CGT_ROOT}/include
)

# _LAUNCHXL_F28379D: LaunchPad pins and 10 MHz crystal in device.h. Remove it
# for a controlCARD (20 MHz crystal, console on GPIO28/29).
target_compile_definitions(${PROJECT_NAME} PRIVATE
    CPU1
    _FLASH
    _LAUNCHXL_F28379D
    $<$<CONFIG:Debug>:DEBUG>
)

# 225: function used without a declaration. fp_mode=relaxed lets float division,
# sqrtf, sinf... compile to TMU instructions.
target_compile_options(${PROJECT_NAME} PRIVATE
    --display_error_number
    --diag_wrap=off
    --diag_warning=225
    --fp_mode=relaxed
)

# 10063: entry point is not _c_int00. Intended: code_start disables the watchdog
# first, then jumps there.
target_link_options(${PROJECT_NAME} PRIVATE
    --diag_suppress=10063
    --stack_size=0x300
    --warn_sections
    --reread_libs
    --entry_point=code_start
    --rom_model
    --search_path=${CGT_ROOT}/lib
)
target_link_libraries(${PROJECT_NAME} PRIVATE
    ${LINKER_CMD}
    ${DRIVERLIB}/ccs/$<IF:$<CONFIG:Debug>,Debug,Release>/driverlib_eabi.lib
    -llibc.a    # not plain libc.a: CMake would turn it into --library=c
)
set_target_properties(${PROJECT_NAME} PROPERTIES LINK_DEPENDS ${LINKER_CMD})

# Emit an Intel .hex next to the .out
add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
    COMMAND ${CGT_ROOT}/bin/hex2000 --quiet --intel --memwidth=16 --romwidth=16
            -o ${PROJECT_NAME}.hex $<TARGET_FILE:${PROJECT_NAME}>
    BYPRODUCTS ${PROJECT_NAME}.hex
    VERBATIM
)
