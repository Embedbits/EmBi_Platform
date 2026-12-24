# Coding Style Check

The **Debug** and **Release** builds check the coding rules with **clang-tidy**. Every C and C++ source is checked right
after its compilation and the findings are printed in the build output:

| Build | Findings | Example |
|---|---|---|
| Debug | warnings, the build continues | `Adc.c:1239:5: warning: if has no else branch [custom-if-without-else]` |
| Release | errors, the build fails | `Adc.c:1239:5: error: if has no else branch [custom-if-without-else,-warnings-as-errors]` |

The UnitTest and IntegrationTest builds are not checked.

## What is checked

- **Every target** of the project (Bsp, Middlewares, Application, the firmware) created after the start of the Bsp
  part, except third-party code (see below).
- **C and C++ sources** (`*.c`, `*.cpp` and the headers they include). Assembler sources are not checked.
- Only the code of the MCU of the build: code under `#if` for another MCU is checked by the build of that MCU.

## Third-party code

Third-party code (ST drivers and CMSIS in Bsp/Ral, FreeRTOS, ThreadX, U8g2, ...) switches the check off in its own
`CMakeLists.txt` (added by `add_subdirectory`), before its targets are created:

```cmake
# Third-party code - not checked by the coding style check of EmBi_Platform (clang-tidy)
set(CMAKE_C_CLANG_TIDY "")
```

The line switches off the C and the C++ sources of the folder's targets. The include directories of such libraries
become system include directories of the other targets (`-isystem`), so their headers are not checked when the own
code includes them.

## Rules

`ClangTidy.yaml` holds the rules:

| Rule | Check |
|---|---|
| No `while` / `do-while` (except `while( 1u )` in the default interrupt handlers of Nvic) | `custom-no-while` |
| Every `if` / `else if` has an `else` | `custom-if-without-else` |
| No function call in an `if` condition | `custom-call-in-condition` |
| No ternary operator, no `switch` | `custom-no-ternary`, `custom-no-switch` |
| No variable with external linkage (`extern`, non-static global) | `custom-no-extern-variable` |
| An empty `void` function contains `return;` | `custom-empty-void-function` |
| Names: functions `Module_Name`, types `module_Name_t`, file scope variables `module_Name` | `custom-function-name`, `custom-type-name`, `custom-global-variable-name` |
| Names: a part of a function name can be a number (`Exti_Line0_1_IsrHandler`), the last part of a function or type name can be a unit `ns`, `us`, `ms`, `mHz`, `mV`, `mC`, `degC`, `ppm`, `ppb`, `permille` (`rcc_Time_ms_t`, `dac_Voltage_mV_t`) | `custom-function-name`, `custom-type-name` |
| Names given by others are accepted: symbols of the linker script (`_sdata`), functions of the C library (`_write`), CMSIS variables (`SystemCoreClock`), positions and masks of register fields (`OCTOSPI_CR_FMODE_Pos`), entry points `AppMain` and `BspMain` | `custom-*`, `bugprone-reserved-identifier`, `readability-identifier-naming` |
| Names: macros and enumerators `UPPER_CASE`, local variables and parameters `lowerCamelCase`, structure members `UpperCamelCase` | `readability-identifier-naming` |
| Names in C++: methods and functions of a namespace `Action_Object` or one `UpperCamelCase` word without the module prefix, private and protected class members `lowerCamelCase` | `custom-function-name`, `readability-identifier-naming` |
| Names of variables and parameters have at least 3 characters | `readability-identifier-length` |
| No magic numbers (`0` and `1` accepted) | `readability-magic-numbers` |
| Braces, one declaration per line, implicit conversions to bool, declarations matching definitions | `readability-*` |
| Common bugs (macro parentheses, `sizeof`, narrowing, signed bitwise operations, ...) | `bugprone-*` |

The `custom-*` checks are clang-query matchers of clang-tidy (`--experimental-custom-checks`).

## Requirements

The artifact **clang** (clang-tidy, clang-format and the built-in headers of clang) in `ArtifactsConfig.txt` of the
project:

```
clang;latest;latest
```

Without it the configuration prints a warning and the code is not checked. clang parses the sources for the target
`arm-none-eabi` with the C library headers of the compiler (`arm-none-eabi-gcc -print-sysroot`) and the C++ library
headers of the compiler for the flags of the project (folders listed by `arm-none-eabi-g++ -E -v`, with the multilib
folder of the core, e.g. `thumb/v6-m/nofp`).

## Files

| File | Content |
|---|---|
| `CodingStyle.cmake` | `CodingStyle_Enable()` called by `Build.cmake` in the Debug and Release build before the Bsp part: sets `CMAKE_C_CLANG_TIDY` and `CMAKE_CXX_CLANG_TIDY` (Release with `--warnings-as-errors=*`); at the end of the configuration the C++ library headers are added to the own targets, the C++ check of the third-party targets is switched off and their include directories become system include directories |
| `ClangTidy.yaml` | Rules of clang-tidy |
