################################################################################
# Author: Mr.Nobody
# file:  IntegrationTesting_Link.cmake
# brief: Linker launcher of the integration test firmware (script mode) - a firmware
#        that does not fit into the flash of the MCU is linked into the RAM.
#
# usage (C_LINKER_LAUNCHER / CXX_LINKER_LAUNCHER of every IT_<NAME>.elf, set by
# IntegrationTesting.cmake):
#   cmake -P IntegrationTesting_Link.cmake -- <link command>
#
# The link command runs unchanged. When it fails because the firmware overflows the memory
# region FLASH (ld: "region `FLASH' overflowed", "will not fit in region `FLASH'"), it runs
# again with RAM variants of its linker scripts (-T <script>), written next to the firmware
# (<firmware>.<script name>.ram.ld):
#   - the section .isr_vector stays in FLASH: the core reads the stack pointer and the reset
#     vector from it after every reset (the tests reset the MCU before every test case) and
#     the exceptions use it (VTOR keeps its reset value), the vectors point into the RAM
#   - every other section of FLASH goes into RAM (">FLASH" -> ">RAM", "AT> FLASH" -> "AT> RAM")
# probe-rs downloads the sections of both regions; the RAM keeps the firmware over the
# resets of the tests. No board, family or MCU is named: the rule is the size only. A
# firmware that does not fit into the RAM either fails with the memory usage of ld.
################################################################################

cmake_minimum_required(VERSION 3.25)

# The link command: the arguments after "--"
set(LINK_COMMAND "")
set(AFTER_SEPARATOR FALSE)
math(EXPR LAST_ARG_IDX "${CMAKE_ARGC} - 1")

foreach(ARG_IDX RANGE 0 ${LAST_ARG_IDX})

    set(ARG "${CMAKE_ARGV${ARG_IDX}}")

    if(AFTER_SEPARATOR)
        list(APPEND LINK_COMMAND "${ARG}")
    elseif(ARG STREQUAL "--")
        set(AFTER_SEPARATOR TRUE)
    endif()

endforeach()

if(NOT LINK_COMMAND)
    message(FATAL_ERROR "IntegrationTesting_Link.cmake: no link command (usage: cmake -P IntegrationTesting_Link.cmake -- <link command>)")
endif()

#------------------------------------------------------------------------------#
# Runs the link command, prints its output, returns the exit code and the output.
#------------------------------------------------------------------------------#
function(itLink_Run RESULT_VAR OUTPUT_VAR)

    execute_process(COMMAND ${ARGN}
                    RESULT_VARIABLE LINK_RESULT
                    OUTPUT_VARIABLE LINK_OUTPUT
                    ERROR_VARIABLE  LINK_OUTPUT)

    if(NOT LINK_OUTPUT STREQUAL "")
        message(NOTICE "${LINK_OUTPUT}")
    endif()

    set(${RESULT_VAR} "${LINK_RESULT}" PARENT_SCOPE)
    set(${OUTPUT_VAR} "${LINK_OUTPUT}" PARENT_SCOPE)

endfunction()

#------------------------------------------------------------------------------#
# Writes the RAM variant of a linker script: .isr_vector stays in FLASH, every other
# section of FLASH goes into RAM.
#
# SCRIPT_PATH [in]: Linker script
# RAM_PATH    [in]: RAM variant to write
#------------------------------------------------------------------------------#
function(itLink_RamScript SCRIPT_PATH RAM_PATH)

    file(READ "${SCRIPT_PATH}" SCRIPT_CONTENT)

    set(HEAD_CONTENT "")
    set(TAIL_CONTENT "${SCRIPT_CONTENT}")

    # The output section .isr_vector (not a KEEP(*(.isr_vector)) inside it) and its region
    string(REGEX MATCH "\n[ \t]*\\.isr_vector[ \t]*[(:][^}]*}[ \t]*>[ \t]*FLASH" VECTOR_SECTION "${SCRIPT_CONTENT}")

    if(NOT VECTOR_SECTION STREQUAL "")
        string(FIND "${SCRIPT_CONTENT}" "${VECTOR_SECTION}" VECTOR_POSITION)
        string(LENGTH "${VECTOR_SECTION}" VECTOR_LENGTH)
        math(EXPR SPLIT_POSITION "${VECTOR_POSITION} + ${VECTOR_LENGTH}")
        string(SUBSTRING "${SCRIPT_CONTENT}" 0 ${SPLIT_POSITION} HEAD_CONTENT)
        string(SUBSTRING "${SCRIPT_CONTENT}" ${SPLIT_POSITION} -1 TAIL_CONTENT)
    endif()

    # FLASH2 and other regions stay; the load address of the initialized data stays in RAM too
    string(REGEX REPLACE "AT>[ \t]*FLASH([^A-Za-z0-9_])" "AT> RAM\\1" TAIL_CONTENT "${TAIL_CONTENT}")
    string(REGEX REPLACE ">[ \t]*FLASH([^A-Za-z0-9_])" ">RAM\\1" TAIL_CONTENT "${TAIL_CONTENT}")

    file(WRITE "${RAM_PATH}"
        "/* RAM variant of ${SCRIPT_PATH} (IntegrationTesting_Link.cmake): the firmware does not fit into FLASH.\n"
        " * .isr_vector stays in FLASH, every other section of FLASH is in RAM. */\n"
        "${HEAD_CONTENT}${TAIL_CONTENT}")

endfunction()


itLink_Run(LINK_RESULT LINK_OUTPUT ${LINK_COMMAND})

if(LINK_RESULT EQUAL 0)
    return()
endif()

if(NOT LINK_OUTPUT MATCHES "region [`']FLASH' overflowed" AND
   NOT LINK_OUTPUT MATCHES "will not fit in region [`']FLASH'")
    message(FATAL_ERROR "Link of the integration test firmware failed (${LINK_RESULT}).")
endif()

# The firmware (-o <file>) and the linker scripts (-T <script>, -T<script>)
set(FIRMWARE_PATH "")
set(RAM_COMMAND "")
set(RAM_SCRIPTS "")
set(NEXT_IS_OUTPUT FALSE)
set(NEXT_IS_SCRIPT FALSE)

foreach(ARG IN LISTS LINK_COMMAND)

    if(NEXT_IS_OUTPUT)
        set(FIRMWARE_PATH "${ARG}")
        set(NEXT_IS_OUTPUT FALSE)
    elseif(ARG STREQUAL "-o")
        set(NEXT_IS_OUTPUT TRUE)
    endif()

endforeach()

if(FIRMWARE_PATH STREQUAL "")
    message(FATAL_ERROR "IntegrationTesting_Link.cmake: the firmware (-o <file>) is not in the link command.")
endif()

foreach(ARG IN LISTS LINK_COMMAND)

    set(SCRIPT_PATH "")

    if(NEXT_IS_SCRIPT)
        set(SCRIPT_PATH "${ARG}")
        set(NEXT_IS_SCRIPT FALSE)
    elseif(ARG STREQUAL "-T")
        set(NEXT_IS_SCRIPT TRUE)
        list(APPEND RAM_COMMAND "${ARG}")
        continue()
    elseif(ARG MATCHES "^-T(.+)$")
        set(SCRIPT_PATH "${CMAKE_MATCH_1}")
    endif()

    if(SCRIPT_PATH STREQUAL "")
        list(APPEND RAM_COMMAND "${ARG}")
    else()
        get_filename_component(SCRIPT_NAME "${SCRIPT_PATH}" NAME_WE)
        set(RAM_PATH "${FIRMWARE_PATH}.${SCRIPT_NAME}.ram.ld")
        itLink_RamScript("${SCRIPT_PATH}" "${RAM_PATH}")
        list(APPEND RAM_SCRIPTS "${RAM_PATH}")

        if(ARG STREQUAL SCRIPT_PATH)
            list(APPEND RAM_COMMAND "${RAM_PATH}")
        else()
            list(APPEND RAM_COMMAND "-T${RAM_PATH}")
        endif()
    endif()

endforeach()

if(NOT RAM_SCRIPTS)
    message(FATAL_ERROR "IntegrationTesting_Link.cmake: the firmware overflows FLASH, but the link command has no linker script (-T).")
endif()

get_filename_component(FIRMWARE_NAME "${FIRMWARE_PATH}" NAME)
message(NOTICE "${FIRMWARE_NAME} does not fit into FLASH - linked into RAM (${RAM_SCRIPTS})")

itLink_Run(LINK_RESULT LINK_OUTPUT ${RAM_COMMAND})

if(NOT LINK_RESULT EQUAL 0)
    message(FATAL_ERROR "${FIRMWARE_NAME} fits neither into FLASH nor into RAM (see the memory usage above).")
endif()
