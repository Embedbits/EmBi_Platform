# Project tools

This module provides a Windows and Linux/Unix scripts, that offers an interactive menu for executing various CMake utility scripts.  
It is designed to simplify project setup and maintenance tasks by grouping commonly used actions into an easy-to-use interface.

---

## 📌 Main screen

After script execution the main menu looks like this:

```
=====================================
0: Exit
1. Add module
2: Add module component
3: Add module CMake file
4: Add tests to existing module
5: Configuration
6: Build
7: Tests
8: Documentation
=====================================
Enter your selection (0-8):
```

Note: The actual menu may vary based on the specific implementation and available scripts.

---

## Create module

This option allows user to create a new module in the project.  
When selected, the script will prompt for the module name and other relevant details, then generate the necessary folder structure and files.

### Folder structure created:

```
ModuleName/
├─ CMakeLists.txt
├─ ModuleName_Port.h
├─ ModuleName_Types.h
├─ ModuleName.c
├─ ModuleName.h
└─ Tests/                        - Unit and integration tests (see Add tests)
```

#### CMakeLists.txt

CMakeLists.txt file will contain basic configuration to include the module in the build system. 
It will generate static library target for the module. The library name will be same as module name with postfix "_Lib".

#### ModuleName_Port.h

This header file will contain public port definitions for the module, such as function prototypes. 
User shall not call any other internal functions directly. This shall be the single entry point for the module.

#### ModuleName_Types.h

This header file will contain all public type definitions, enums, structs and macros.

#### ModuleName.c

This source file will contain the implementation of the module's functions.
This file is usually used as public API for the module. All necessary external functions shall be encapsulated here same as public functions defined in ModuleName_Port.h.

#### ModuleName.h

This header file will contain internal type definitions, enums, structs and macros used only within the module.

---

## Add component

This option allows user to add new component to an existing module.
When selected, the script will prompt for the module name and component details, then generate the necessary files within the specified module.

### Folder structure created:

```
ModuleName/
├─ CMakeLists.txt                - Existing file
├─ ModuleName_Port.h             - Existing file
├─ ModuleName_Types.h            - Existing file
├─ ModuleName.c                  - Existing file
├─ ModuleName.h                  - Existing file
├─ ModuleName_ComponentName.c    - New component source file
└─ ModuleName_ComponentName.h    - New component header file
```

---

## Add CMake file

This option allows user to create or update the CMakeLists.txt file for a specific module.

---

## Add tests

This option copies the testing template (`Test_Handler/Template`) into an existing module - unit
tests (`UT`), integration tests (`IT`) or both (`ALL`). "Create module" calls the same script
(`Test_Handler/TestInit.cmake`), so every new module has its tests from the start. Existing files
are never overwritten, registration of the tests (`UnitTesting_AddPath`,
`IntegrationTesting_AddPath`) is added to `CMakeLists.txt` of the module if missing.

The testing frameworks (`UnitTesting`, `IntegrationTesting`) are independent of the target - every
test set lists and initializes everything it needs itself:

```
ModuleName/Tests/
├─ UnitTests/
│  ├─ CMakeLists.txt             - UnitTesting_Add_Test (mocks, target emulation, HOST_LIBS)
│  └─ Test_ModuleName.c          - Unity test cases on host
└─ IntegrationTests/
   ├─ CMakeLists.txt             - IntegrationTesting_Add_Test (all libraries of the firmware)
   ├─ ItTest_ModuleName.c        - Unity test cases on target
   ├─ ItTarget_ModuleName.c      - Target interface: entry point, init, debug freeze, faults, reset
   └─ BspMain.h                  - Entry point called by StartUp
```

Direct call:

```bash
cmake -DTEST_INIT_MODULE_PATH=Bsp/Mcal -DTEST_INIT_MODULE_NAME=Gpio -DTEST_INIT_TYPES=IT -P CMake/HelperTools/Test_Handler/TestInit.cmake
```

---

## Build

This option configures and builds the project (`Build_Handler/Build_Handler.cmake`). The script lists
all MCUs of the project - configure presets of the project `CMakePresets.json` (project root) - and
asks for the build type (`Debug` / `Release` / `Integration test binaries`). Preset `<MCU>_<BuildType>` is
configured and built, the output is stored in `Build/<MCU>_<BuildType>`.

*Integration test binaries* builds the firmware of the integration tests of the MCU (`IT_<NAME>.elf`, `.hex`, `.map`
of every test set) for an analysis, the tests are not executed: preset `<MCU>_IntegrationTest` with board = MCU
(`IT_BOARD_<MCU>`), no boards file (no fixture of a detected board) and no coverage - no probe or IT agent is needed.
After the configuration the script lists the test sets of the MCU and asks for one test set (target `IT_<NAME>`) or
all test sets (0).

Direct call (from `EmBi_Platform` folder):

```bash
cmake -DFUNCTION_ID=MCU_LIST                          -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
cmake -DFUNCTION_ID=BUILD -DMCU_ID=8 -DBUILD_TYPE=Release -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
cmake -DFUNCTION_ID=IT_BUILD_SET_LIST -DMCU_ID=8      -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
cmake -DFUNCTION_ID=BUILD -DMCU_ID=8 -DBUILD_TYPE=IntegrationTest -DTEST_ID=2 -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
cmake -DFUNCTION_ID=BUILD -DBOARD=STM32H503xB -DBUILD_TYPE=Debug -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
```

`BOARD` (a board name of the detection or a target `<board>@<host>:<probe>` of the board lists) builds the preset of
the MCU of the board in the build folder of the board `Build/<MCU>_<Debug|Release>_<board>` with the configuration
of the board (`TARGET_BOARD`: fixture `IT_FIXTURE` / `IT_FEATURE_<X>` and the own `defines` of `ItBoards.json`,
`CMake/IntegrationTesting/README.md`, *Board fixtures*).

---

## Tests

This option builds and executes unit tests (host) or integration tests (board):

1. Test type - `Unit tests` or `Integration tests`.
2. Target - MCU of the project presets (unit tests, preset `<MCU>_UnitTest`) or connected board
   (integration tests - boards of this machine and of the IT agents of `ItHosts.json` are detected
   before the list is printed, MCU of every probe identified by `Bsp/Ral/RalPresets.json`, optional
   `IntegrationTestBoards.json` of the project as override, stored in `Build/IntegrationTestBoards.json`;
   one item per physical board `<board> - <name of the board> [@ <IT agent>]`, the preset of its board
   configured with `INTEGRATION_TEST_BOARD=<board>`, `INTEGRATION_TEST_PROBE=<its probe>` and
   `INTEGRATION_TEST_HOST=<its IT agent>` - the firmware of a board of an IT agent is executed there,
   see `CMake/IntegrationTesting/README.md`) or all connected boards.
3. The preset is configured and built, test sets of the build (CTest labels = names of the test
   sets, eg. `Gpio`, `ModBus_Crc`) are listed.
4. One test set or all of them (`0`) are executed (`ctest --preset <preset> -L ^<TestSet>$`).
5. Results are printed per test set (passed / failed / skipped) with the list of failed and skipped
   tests, taken from the JUnit file `Build/<preset>/<Unit|Integration>TestResults.xml`.

```
=====================================
Test results
=====================================
PASSED  Crsf_Crc: passed 7, failed 0, skipped 0
FAILED  Gpio: passed 12, failed 1, skipped 0
-------------------------------------
FAIL  Gpio.It_Gpio_Set_PinPull_InputPullUp_PinReadsHigh
-------------------------------------
Total: passed 19, failed 1, skipped 0
=====================================
```

Direct call (from `EmBi_Platform` folder):

```bash
cmake -DFUNCTION_ID=TEST_TARGET_LIST -DTEST_TYPE=UT                         -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
cmake -DFUNCTION_ID=TEST_BUILD       -DTEST_TYPE=UT -DTARGET_ID=8           -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
cmake -DFUNCTION_ID=TEST_RUN         -DTEST_TYPE=UT -DTARGET_ID=8 -DTEST_ID=0 -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
```

Integration tests on all connected boards - the last entry of the boards list (`All connected boards`):
presets of all detected boards are only configured to list their test sets, the execution is done by
`CMake/IntegrationTesting/IntegrationTesting_AllBoards.cmake` (connected boards are detected again,
built and tested, `IT_LABEL` = selected test set; the boards of the IT agents too). Results are printed per
probe from `Build/<preset>/IntegrationTestResults_<sn>.xml` (`IntegrationTestResults_<host>_<sn>.xml` of an IT agent).

---

## Documentation

This option generates Doxygen documentation (HTML) of the project for selected MCU of the project
presets. Preset `<MCU>_Debug` is configured with `DOXYGEN_ENABLED=ON` into its own build folder
`Build/<MCU>_Doxygen` (the firmware build folders are not touched) and target `Doxygen` is built.
Every module registers its folder by `Doxygen_AddPath()` (condition `DOXYGEN_AVAILABLE`), the project
`README.md` is the main page. Output: `Build/<MCU>_Doxygen/Doxygen/html/index.html`.

Requirements (`ArtifactsConfig.txt` of the project):
- `doxygen;1.17.0;latest` - documentation generator (1.18.0 does not resolve references to static
  functions and variables)
- `graphviz;latest;latest` - optional, diagrams (include / call graphs) are generated if `dot` can be
  executed

Doxygen settings for C firmware are set by `CMake/Build.cmake` (static symbols extracted, compile
definitions and MCU predefined, GCC attributes ignored). Any `DOXYGEN_<TAG>` variable defined by the
project `CMakeLists.txt` before the platform is included overrides the default value.

Direct call (from `EmBi_Platform` folder):

```bash
cmake -DFUNCTION_ID=DOCS -DMCU_ID=8           -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
cmake -DFUNCTION_ID=DOCS -DMCU=STM32F411xE    -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
```

---

## Initialization
  
When selected, the script will display a submenu with various initialization options.

```
=====================================
0: Back to main menu
1: BSP module - Configuration
2: BSP module - Update version
3: Middleware module - Configuration
4: Middleware module - Update version
5: Documents module - Configuration
6: Module update (Updater)
7: Artifacts (artifacts handler)
8: STM32CubeIDE project initialization
9: VSCode project initialization
10: Detect connected boards (STM32CubeIDE debug configurations)
=====================================
Enter your selection (0-10):
```

The project structure (`ArtifactsConfig.txt`, `CMakeLists.txt`, `CMakePresets.json` and the `Application` layer) is
initialized at the beginning of *BSP module - Configuration* (`Prj_Handler.cmake`, `App_ModuleHandler.cmake`), before
the BSP itself is composed. Already existing files are kept.

*Middleware module - Configuration / Update version* asks for the project first when the platform root folder has more
projects (projects of the cores of a multi-core MCU, `FUNCTION_ID=PROJECT_LIST` of `Mw_ModuleHandler.cmake`): the
middleware goes to `<project>/Middlewares` (`-DPROJECT_ID`), its submodule is registered in the repository of the
platform root folder. A project root with one project is not asked.

---

### STM32CubeIDE project initialization

Generates the STM32CubeIDE project of the project (`Prj_Handler/Prj_CubeIDE_Handler.cmake`) into `STM32CubeIDE/`.
The BSP module has to be configured first (the MCUs are taken from the project presets). The script asks for the
project name - the name of the STM32CubeIDE project, which is also the firmware name (`PROJECT_NAME` of the project
`CMakeLists.txt`, firmware `<name>_<build type>.elf`, as the firmware name of the VSCode project initialization).

```
cmake -DFUNCTION_ID="INIT" [-DFIRMWARE_NAME=Fw] [-DCUBEIDE_PATH=<folder STM32CubeIDE>] -P Prj_CubeIDE_Handler.cmake
cmake -DFUNCTION_ID="BOARDS" [-DCUBEIDE_PATH=<folder STM32CubeIDE>] -P Prj_CubeIDE_Handler.cmake
```

| File | Content |
|---|---|
| `.project` | Project `<firmware name>`, linked folders `Application`, `Bsp`, `Build`, `EmBi_Platform`, `Middlewares` |
| `.cproject` | Configurations `<MCU>_Debug`, `<MCU>_Release` and `<MCU>_IntegrationTest` of all MCUs of the project presets (`<MCU>_IntegrationTest`: firmware of the integration tests of the MCU, `IT_<NAME>.elf` / `.hex` / `.map`, without execution - board = MCU, no boards file, no coverage) |
| `.settings/language.settings.xml` | Indexer of every configuration - `compile_commands.json` of its build folder |
| `.settings/org.eclipse.cdt.core.prefs` | PATH of every configuration starts with the folder of the CMake of Setup |
| `Launch/<project> <MCU>_Debug.launch` | Debugging of the Debug firmware of every MCU (ST-LINK GDB server, stops in `AppMain`) |
| `Launch/Boards/<name> Debug.launch` | Debugging of a connected board (Debug menu): launch group of `<name> Prepare` and `<name> Session`, `<name>` = `<project> <board name> (<host>)` |
| `Launch/Boards/<name> Prepare.launch` | External tool: Debug build of the board (`Build/<MCU>_Debug_<board>`, its configuration of `ItBoards.json`), option bytes, GDB server of a board of an IT agent (`Prj_VSCode_ProbeRs.cmake DEBUG_SERVE`) |
| `Launch/Boards/<name> Session.launch` | Debug session of the board: GDB server of the IT agent (GDB Hardware Debugging) or ST-LINK GDB server of a board of this machine |
| `Launch/Boards/<name>.cmake` | The board of `Prepare`: target, MCU, host, probe, ports, probe-rs chip |

- **Debugging of the connected boards** - the initialization and *Setup - Detect connected boards* (`FUNCTION_ID=BOARDS`)
  detect the boards of this machine and of the IT agents of `ItHosts.json` (the detection of VS Code, `ItBoards.json`
  is updated) and generate the debug configurations of every board of a single-core MCU of the project (those of an
  earlier detection are removed); nothing is detected when a debug configuration starts - detect the boards again
  after a change. `<name> Debug` starts `<name> Prepare` (its output in the console of STM32CubeIDE, `CLICOLOR_FORCE=1`
  - the console shows the colors of the banners of the builds), then the session:
  - **Board of an IT agent** - Prepare starts `embi-agent debug-server --server gdb` of the agent behind
    `ssh -tt -L <port of this machine>:127.0.0.1:<port of the agent>` (probe lock and probe-rs of the agent, as
    *EmBi: Debug on board* of VS Code); the session (GDB Hardware Debugging, gdb of the toolchain of STM32CubeIDE)
    connects to `127.0.0.1:<port>` when Prepare prints `EmBi: GDB server listening on port`: `monitor reset halt`,
    `load` of the firmware of the board, `monitor reset halt`, stop in `AppMain`. The end of the session stops the GDB
    server and releases the probe. Agent tools without the GDB server (`servers` of `embi-agent version`) are
    reported before the start - the pipeline ItAgentUpdate installs the current ones.
  - **Board of this machine** - Prepare ends after the build and the option bytes; the session is the ST-LINK GDB
    server of STM32CubeIDE with the serial number of the probe of the board (the probe lock is not taken).
  - Not supported yet: boards of a multi-core MCU, projects of the cores.

- **Build** - a configuration configures CMake by the project preset of the same name (`--preset <MCU>_<build type>`)
  into `Build/<MCU>_<build type>`, the build folder of VS Code and of the Setup builds. STM32CubeIDE starts CMake
  from the PATH of the configuration - the CMake of Setup is used, not the CMake bundled with STM32CubeIDE.
- **MCU settings** - the MCU of STM32CubeIDE of a preset `<name>x<flash>` is the first MCU `<name>?<flash>*` of the
  MCU database (`stm32targets.xml`) of the newest STM32CubeIDE installed in a default folder (`C:/ST`,
  `C:/Program Files/ST`, `/opt/st`, `/Applications`) or in `CUBEIDE_PATH`. The database gives the CPU, the core and
  the access port of the debugger (e.g. STM32H5 access port 1, the Cortex-M4 of STM32H755 access port 3).
- **Projects of the cores of a multi-core MCU** - the initialization of the platform root folder initializes also the
  STM32CubeIDE projects of the cores (`CM7/STM32CubeIDE`, `CM4/STM32CubeIDE`, missing projects of the cores are
  created by `Prj_Handler.cmake CORE_PROJECTS`). The project of the first core downloads the Debug firmware of all
  cores, the projects of the other cores attach to the running chip without a reset (shared ST-LINK, GDB port
  61234 + 4 * index of the core). Import all projects with *File > Import > Existing Projects into Workspace* and
  *Search for nested projects*; start the debugging of the first core first.
- Generated files contain the mark *Generated by EmBi_Platform Setup (STM32CubeIDE project initialization)*. An
  existing file without the mark (created by user or rewritten by STM32CubeIDE - e.g. `language.settings.xml` after
  the first build) is kept as `<file>.bak`, debug configurations without the mark are kept.
- The CMake configure builder of STM32CubeIDE writes to its console - it does not run in the headless build of
  STM32CubeIDE (`stm32cubeidec -application org.eclipse.cdt.managedbuilder.core.headlessbuild`), the build
  folder is configured by the Setup build or VS Code there.

---

### VSCode project initialization

Generates the VSCode configuration of the project (`Prj_Handler/Prj_VSCode_Handler.cmake`) into `.vscode/`.
The script lists MCUs of the project presets and asks for MCUs of the debug configurations (IDs separated by
comma, `0` = all MCUs). The initialization does not access any hardware and does not run probe-rs - the MCUs are
selected by the user. The MCUs come from `Bsp/Ral/RalPresets.json`; if the BSP
module is not configured yet, the option informs about it and offers a return to the menu.

After the MCU selection the script asks for the firmware name (without spaces and build type, empty = the current
name is kept). The name is written to `set(PROJECT_NAME ...)` of the root `CMakeLists.txt` as
`<name>_${CMAKE_BUILD_TYPE}` and the debug configurations and the flash task use the firmware
`<name>_<build type>.elf`.

```
.vscode/
├─ tasks.json                    - Build, clean rebuild, flash, unit tests, integration tests, board detection, serial monitor of a board of an IT agent, Setup
├─ launch.json                   - probe-rs debugging (firmware, attach, integration test firmware, picked board of this machine or of an IT agent), unit tests (gdb)
├─ settings.json                 - CMake Tools with presets, IntelliSense, excludes (other settings are kept)
├─ c_cpp_properties.json         - IntelliSense configuration provided by CMake Tools
└─ extensions.json               - Recommended extensions (CMake Tools, C/C++, probe-rs Debugger, Serial Monitor)
```

Tasks (`Terminal > Run Task`, `Ctrl+Shift+B` build, `Run Test Task`) ask for MCU, build type, board and test set and
execute `Build_Handler.cmake` - the same flow as the menu options *Build* and *Tests*:

| Task | Description |
|------|-------------|
| `EmBi: Build` | Configuration and build of `<MCU>_<Debug/Release>` (default build task) |
| `EmBi: Clean rebuild` | Configuration without CMake cache (`--fresh`), build `--clean-first` |
| `EmBi: Build for board` | Build of a picked board (Debug / Release) in its build folder `Build/<MCU>_<type>_<board>` with its configuration (fixture, own defines) |
| `EmBi: Build integration tests` | Configuration and build of `<MCU>_IntegrationTest` without execution - the firmware of all test sets or of the picked test set (target `IT_<NAME>`, the test set picker of *Integration tests*; a test set not registered for the MCU is an error) (`IT_<NAME>.elf`, `.hex`, `.map`) for an analysis; board = MCU (`IT_BOARD_<MCU>`), no boards file (no fixture of a detected board), no coverage; no probe or IT agent needed |
| `EmBi: Flash` | Build of a picked board (its MCU and configuration, as *Build for board*), flashing by probe-rs and reset - a board of this machine under the probe lock, a board of an IT agent through its agent tools (`embi-agent flash`) |
| `EmBi: Unit tests` | Build of `<MCU>_UnitTest`, execution of a test set (empty = all), summary (default test task) |
| `EmBi: Integration tests` | Detection of boards (this machine and IT agents of `ItHosts.json`), build and execution on the picked physical board - local or on its IT agent - (or all connected boards), summary |
| `EmBi: Detect connected boards` | Detection of the boards of this machine and of all IT agents of `ItHosts.json` (`Build/IntegrationTestBoards.json`, read by the board pickers of the other tasks), printed without the numbered list of the menu (`FUNCTION_ID=DETECT_BOARDS`) |
| `EmBi: Serial monitor on board` | The virtual COM port of a picked board of an IT agent (and the baud rate) on `127.0.0.1:<port>` of this machine for the Serial Monitor in TCP mode, until the task is terminated (below) |
| `EmBi: Setup` | This menu in the VSCode terminal |

Debug configurations of every selected MCU (debug adapter of the probe-rs extension, `probe-rs dap-server`):

- `EmBi: Debug <MCU>` - builds `<MCU>_Debug`, flashes and runs the firmware
- `EmBi: Attach <MCU>` - attaches to the running firmware without flashing
- `EmBi: Debug integration test <MCU>` - flashes an integration test firmware selected from the list (built by the
  task *Integration tests*)
- `EmBi: Debug unit test <MCU>` - host gdb (gcc artifact) debugging of a unit test executable (built by the task
  *Unit tests*)

Debug configurations of a picked board - a board of this machine or of an IT agent of `ItHosts.json` (see
`IntegrationTesting/README.md`, *Boards of IT agents*), picked from the connected boards (detected when the
configuration is started, one entry per physical board: `<board> - <name of the board>`, host):

- `EmBi: Debug on board` - builds the Debug firmware of the board (`Build/<MCU>_Debug_<board>`, its fixture and own defines), flashes and runs it
- `EmBi: Debug integration test on board` - flashes an integration test firmware of the MCU of the board selected
  from the list (built by the task *Integration tests*)

The configuration is the same for a local board and for a board of an IT agent (F5, breakpoints, registers, RTT):

1. The hidden `preLaunchTask` (`EmBi: Prepare debugging on board`, background task, `Prj_VSCode_ProbeRs.cmake`
   `DEBUG_SERVE`) builds the firmware and starts the debug server of the probe of the board - here, or on the IT
   agent over `ssh -tt -L <port>:127.0.0.1:<port of the agent>` (the host scripts are copied to `/tmp/embi-<random>` of
   the agent and removed after the session; the agent uses its probe-rs in the version of this machine).
2. The debug server locks the probe for the whole session (`IntegrationTesting_Lock.cmake`): a board used by another
   client (a job of the integration test pipeline, tests) is not debugged - the task ends with the holder of the board.
   A pipeline job waits for a board being debugged.
3. VS Code connects when the server prints `EmBi: debug server listening on port <port>`; the probe-rs extension
   sends the firmware and the SVD file to the server (`remoteServerMode`), the server needs no file of this machine.
4. The session ends the server (one session, `--single-session`), the SSH connection and the task; a broken SSH
   connection ends the server on the agent too (`-tt`), the lock is released by the operating system.

The probe of the picked board is given (`probe`), so two boards of one MCU are told apart. The ports are given by the
board (`127.0.0.1:30000-39999` of this machine without the excluded port ranges of Windows, `40000-49999` of the agent).
The Debug and IntegrationTest builds on Windows record the source paths with the drive letter in lower case
(`-fdebug-prefix-map`, `Build.cmake`) - VS Code sends the paths of breakpoints so and the debug server of a Linux agent
compares them case sensitively.

probe-rs configurations have RTT enabled - RTT channels of the firmware (SEGGER RTT control block) are shown in the
terminal of the debug session. Firmware output over ST-LINK VCP (USART) is read by the recommended Serial Monitor
extension - the VCP of a board of this machine is a serial port of this machine, the VCP of a board of an IT agent is
opened by the task `EmBi: Serial monitor on board`:

1. The task asks for the board (boards of the IT agents, detected now, `PICK_SERIAL_BOARD`) and the baud rate and starts
   the serial server of the agent tools (`embi-agent serial-server`, see `IntegrationTesting/README.md`, *IT agent
   interface*) behind `ssh -tt -L <port>:127.0.0.1:<port of the agent>` (`SERIAL_SERVE`). It prints the port:
   `EmBi: Serial Monitor - Monitor Mode TCP, Host 127.0.0.1, Port <port>, Start Monitoring`.
2. In the Serial Monitor panel: *Monitor Mode* `TCP`, *Host* `127.0.0.1`, *Port* `<port>`, *Start Monitoring*. The
   output of the board is shown, a sent text goes to the board. Stop / start of the monitor reconnects (one client at
   a time); the output of the board without a connected monitor is dropped.
3. The probe is not locked - the board is debugged (`EmBi: Debug on board`) and tested while the monitor is open. One
   serial monitor per board: a second one (another machine) ends with the holder of the first one.
4. Terminating the task closes the port: the SSH connection ends and the serial server of the agent with it.

The ports are given by the board (`127.0.0.1:20000-29999` of this machine without the excluded port ranges of
Windows, `50000-59999` of the agent), so the Serial Monitor keeps the port of a board.

The probe is not written to `launch.json` (it is selected by the debug adapter). `launch.json` contains no path of
probe-rs: the probe-rs configurations start the debug adapter through CMake (`"runtimeExecutable": "cmake"`,
`Prj_Handler/Prj_VSCode_ProbeRs.cmake`), which runs the probe-rs artifact of the artifacts cache with the arguments of
the extension (probe-rs of the system is not used). The artifact is downloaded by the artifacts handler by the
`preLaunchTask` of the configuration (`EmBi: Provide probe-rs`, a part of the hidden task `EmBi: Prepare <MCU>_Debug`
of the debug configuration), because the extension waits only 5 s for the debug adapter.

The generated files contain no static values of the project - the lists of MCUs, boards and test sets of the tasks and
the chip, the SVD file, the firmware files, the lists of tests and the gdb of the debug configurations are inputs resolved by CMake when
the task or the debug configuration is started (extension *Tasks Shell Input*, `augustocdias.tasks-shell-input`, which runs
`Prj_VSCode_Handler.cmake`). A new test, a new MCU or a changed firmware name is used without the initialization:

| Function (`-DFUNCTION_ID=`) | Used by | Output |
|-----------------------------|---------|--------|
| `PICK_MCU` | tasks | MCUs of the project presets |
| `PICK_BOARD` | tasks | connected boards of this machine and of the IT agents (detected now, one option per physical board, value = ID `<board>@<host>:<probe>`), all connected boards; no board: no option, the error of the input names the IT agents whose detection failed (`failed` of `Build/IntegrationTestBoards.json`) - also of `PICK_DEBUG_BOARD` and `PICK_SERIAL_BOARD` |
| `PICK_TEST_SET` (`-DTEST_TYPE=UT/IT`) | tasks | test sets = names of the tests registered in the project (the first option = all) |
| `DEBUG_CHIP` (`-DMCU=`) | debug | probe-rs chip: board chip of `ItBoards.json`, device of the MCU identification of `Bsp/Ral/RalPresets.json` or the MCU name (the first one probe-rs knows if the artifact is in the cache, otherwise the first defined) |
| `DEBUG_SVD` (`-DMCU=`) | debug | SVD file of the MCU (peripheral registers of the debugger, `coreConfigs[].svdFile`) from the Ral module `Svd` of the BSP (`Bsp/Ral/Svd/<Device>.svd`): the file `Bsp/Ral/Svd/Devices.csv` (`Device;Core;File;Pack`, generated by the importer from the pack descriptions of ST) assigns the file to a device, the device is the one of the MCU identification of `Bsp/Ral/RalPresets.json`, otherwise the first device whose name matches the MCU (`x` of the MCU name = any character). No file of the host is used. An MCU without an SVD file (BSP without the module `Svd`, a device ST delivers no SVD file for) prints the expected path with a warning, the debugger runs without the peripheral registers. The row of the core 0 is used (a multi core device, e.g. STM32H745, has a row per core, ordered by the access port) |
| `DEBUG_FIRMWARE` (`-DMCU=`) | debug | firmware file: build directory of the preset and the firmware name of the root `CMakeLists.txt` (the same file the flash task uses) |
| `DEBUG_TESTS` (`-DTEST_TYPE=UT/IT -DMCU=`) | debug | test executables of the MCU registered in the project (`Build/<MCU>_<UnitTest|IntegrationTest>`; unit tests need the build of the task *Unit tests*) |
| `DEBUG_GDB` (`-DMCU=`) | debug | host gdb of the artifact `gdb`, otherwise `gcc`, in the version configured for the unit test preset of the MCU; gdb of the system is not used |
| `PICK_DEBUG_BOARD` | debug, tasks | connected boards of this machine and of the IT agents (detected now): `<ID>\|<board> - <name>\|<host>`, ID `<board>@<host>:<probe>` (inputs `debugBoard`, `buildBoard`, `flashBoard`) |
| `DEBUG_BOARD_SERVER` (`-DTARGET=<ID>`) | debug | `127.0.0.1:<port>` of the debug server of the picked board; writes `Build/DebugTarget.cmake` (the board for the `preLaunchTask`) |
| `DEBUG_BOARD_PROBE`, `_CHIP`, `_SVD`, `_FIRMWARE`, `_TESTS` (`-DTARGET=<ID>`) | debug | probe of the picked board, chip / SVD file / Debug firmware of the board / integration test firmwares of its MCU (as `DEBUG_CHIP`, `DEBUG_SVD`, `DEBUG_FIRMWARE`, `DEBUG_TESTS`) |
| `PICK_SERIAL_BOARD` | tasks | connected boards of the IT agents (detected now, as `PICK_DEBUG_BOARD` without the boards of this machine) |

The generated configuration uses VSCode extensions (CMake Tools, C/C++, probe-rs Debugger, Serial Monitor and
*Tasks Shell Input*, without which the tasks and debug configurations with inputs do not start - `shellCommand.execute not
found`). The initialization checks the extension folders of VSCode (`~/.vscode/extensions`, Insiders, VSCodium, Cursor, remote
server; extensions in `.obsolete` count as uninstalled) and lists the missing ones; the Setup menu then offers their
installation by the `code` command (`EXTENSIONS_CHECK` prints the missing extensions, `EXTENSIONS_INSTALL` installs
them - nothing is installed without the answer of the user).

Only the build types (`Debug`, `Release`) are a fixed list. The system requirements are CMake and git, every other tool
(probe-rs, gdb, compilers) is an artifact of the artifacts cache **in the version configured for the preset**
(`ARTIFACTS_HANDLER_REQ_LIST` of the preset of the MCU or `ArtifactsConfig.txt`, see `ArtifactsHandler/README.md`,
*ArtifactsResolver*): probe-rs by the integration test preset of the MCU, gdb by the unit test preset of the MCU. The
newest version found in the cache is never used instead of the configured one.

Generated files start with the comment `// Generated by EmBi_Platform Setup ...`. Existing files without it are kept
as `<file>.bak`. Repeat the initialization after change of the MCUs of the debug configurations.

---

### Projects of the cores of a multi-core MCU

Every core of a multi-core MCU (STM32H745 / H747 / H755 / H757: `CM7`, `CM4`) has its own project, a normal EmBi
project built once. The projects of the cores are subfolders of the project root folder and share `EmBi_Platform`
and `Bsp` in it (one version of the startup, Mcal and linker for all cores):

```
ProjectRoot/
├─ EmBi_Platform/, Bsp/          - shared by the projects of the cores
├─ CM7/                          - project of the core (TARGET_CORE "CM7", TARGET_CORES "CM7;CM4")
│  ├─ CMakeLists.txt               - project CMake file, PLATFORM_ROOT_PATH = parent folder
│  ├─ CMakePresets.json            - presets of the MCUs with the core, includes ../EmBi_Platform, ../Bsp
│  ├─ ArtifactsConfig.txt, ItBoards.json, ItHosts.json
│  ├─ Application/, Middlewares/   - application and middlewares of the core
│  ├─ Build/, .vscode/
├─ CM4/                          - project of the core CM4
└─ ProjectRoot.code-workspace    - VS Code workspace: projects of the cores and the shared Bsp
```

*VSCode project initialization* (Setup) creates the projects when the MCUs of the project (BSP) include an MCU whose
Ral preset lists its cores (identification `cores`, `ral-presets.sh` of Bsp_Linker) - after the VS Code configuration
of the project root, with the cores of the first multi-core MCU:

```
cmake -DFUNCTION_ID=CORE_PROJECTS -DMCU=STM32H755xI -DMCU_IDS=STM32H755xI -DFIRMWARE_NAME=Fw -P EmBi_Platform/CMake/HelperTools/Prj_Handler/Prj_Handler.cmake
```

The function creates the subfolder of every core with the files above (the root `ArtifactsConfig.txt`,
`ItBoards.json`, `ItHosts.json` are copied, existing files are kept), generates the presets and the Application
layer in it and runs the VSCode project initialization of every project, which writes the workspace: the debug
configurations of the selected multi-core MCUs (`MCU_IDS` - names or IDs, all MCUs of the core if none of the
selected MCUs is a multi-core MCU) and the firmware name with the core (`Fw_CM7_<build type>.elf`, empty = kept).
Open `ProjectRoot.code-workspace` in VS Code - the tasks and debug configurations of every project run in its folder
(`../EmBi_Platform/...`).

The tasks of the projects of the cores are hidden, the workspace has every task once. *Build*, *Clean rebuild*,
*Build for board*, *Flash*, *Unit tests* and *Integration tests* ask for the core first - a core or *All cores* (the projects of
all cores one after another in the order of `TARGET_CORES`, a failed project stops the task; `RUN_CORES` of
`Prj_VSCode_Handler.cmake` in the project root folder), the other tasks run in the project of the first core. The
inputs of the project of a core have own task IDs (`<core>_<id>`, Tasks Shell Input searches the inputs of all
folders of the workspace). The test sets and the test executables of the debug configurations of a project of a core
include the tests of the shared Bsp (unit tests in `Build/<preset>/UnitTests/External/Bsp`, integration tests in
`Build/<preset>/Bsp`).

The debug configurations of the project of a core debug its core: probe-rs `coreIndex` and the SVD file of the core
(row of the core in `Devices.csv` of Ral/Svd) are the index of `TARGET_CORE` in the cores of the MCU (pack order,
STM32H755: `CM7` 0, `CM4` 1). A debug session flashes and debugs one core - probe-rs uses the first core
configuration only. The preLaunchTask of the debug configurations of the MCU and of a picked board therefore builds
the Debug firmware of the projects of the other cores (the same MCU or board) and flashes it first (step *EmBi: Other
cores \<MCU\>_Debug*, `OTHER_CORES` of `Prj_VSCode_Handler.cmake`; a board of an IT agent is flashed by its agent
tools) - the `CM4` waits for the `CM7` in the startup.

#### Debugging of all cores at once (*EmBi: Debug all cores \<MCU\>*)

The workspace has an additional debug configuration per MCU with all cores of the projects - one session of the
extension **cortex-debug** (`marus25.cortex-debug`, recommended by the workspace) with the GDB server of probe-rs
(`probe-rs gdb`: the cores of one architecture are threads of one GDB server - STM32H755: thread 1 `cm7`, thread 2
`cm4`). The debug configurations of the projects (probe-rs extension, one core) are not changed.

- preLaunchTask *EmBi: Prepare all cores \<MCU\>_Debug* (background task, `SERVE_ALL_CORES`): the Debug firmware of
  every core is built and flashed, the option bytes are compared and written, the MCU is reset and the GDB server
  waits on `127.0.0.1:<port>` (40000 + hash of the MCU, outside of the excluded port ranges of Windows; the only
  connected probe as the debug configurations of an MCU).
- The task stops the GDB server and ends when the session disconnects (or when no session connects within 300 s) -
  the next start builds and flashes again. A GDB server left by a terminated task (`Build/AllCoresGdbServer.pid` of
  the project of the first core) is stopped by the next start.
- The session attaches to the running firmware - both cores are halted; the symbols of the firmware of every core
  are loaded (`symbolFiles`), the SVD file is the one of the first core, gdb is `arm-none-eabi-gdb` of the artifact
  `gcc-arm-none-eabi`.
- A breakpoint stops all cores (all-stop of probe-rs); Continue runs all cores, a step runs the selected core only.
- **RTT is not supported** in this debug configuration (the GDB server of probe-rs has no RTT) - the debug
  configurations of the projects of the cores show it.
- Limits of probe-rs 0.32.0: `monitor reset halt` halts one core only (the session therefore attaches after the reset
  of the preLaunchTask, a new start of the firmware = a new start of the debug configuration); a finished step is
  reported without its core (GDB takes the selected thread). A board of an IT agent is not supported.

A subfolder of the project root folder with its own `CMakeLists.txt` and `CMakePresets.json` is the project root of
the scripts (`SysConfig.cmake`): `CMAKE_SOURCE_DIR` of the configuration, the working folder of a script. Bsp, Ral
presets and SVD files are taken from the platform root folder (`SysConfig_Get_PlatformRootPath`). A project in the
project root folder (single-core MCU) is unchanged - both folders are the same.

---

### Initialize folder structure

This option creates the basic folder structure for the project, including directories for source files, headers, and tests.

#### Folder structure created:

```
ProjectRoot/
├─ CMakeLists.txt                - Project root CMake file 
├─ ArtifactsConfig.txt           - Artifacts configuration file 
├─ Application/                  - Project application part
│  ├─ AppCom/                      - Application communication modules
│  ├─ AppComp/                     - Application components (Low level logic)
│  ├─ AppFun/                      - Application functionalities (High level logic)
│  ├─ AppCore/                     - Application core (Top level logic)
│  ├─ AppMain/                     - Application main file
│  └─ App.cmake                    - Application CMake file
├─ Middlewares/                  - Project middlewares part
├─ BSP/                          - Board Support Package
└─ STM_Template/                 - CMake build system submodule 
```

--- 

### Initialize BSP module

This option initializes the Board Support Package (BSP) module. Script will ask for target microcontroller and set up necessary files and configurations.

#### BSP Folder structure created:

```
BSP/                          - Board Support Package
├─ Hal/                         - Hardware Abstraction Layer
├─ Mcal/                        - Microcontroller Abstraction Layer
├─ Ral/                         - Register Abstraction Layer 
├─ Linker/                      - Linker script
├─ Startup/                     - Startup files
├─ Docs/                        - BSP documentation
└─ Bsp.cmake                    - BSP CMake file
```

---

### Artifacts (artifacts handler)

The build tools of the project (ninja, gcc-arm-none-eabi, doxygen, probe-rs, ...) are artifacts. The artifacts handler
(`CMake/ArtifactsHandler`, see its README) installs them into the artifacts cache folder, normally as a part of the project
configuration. This option lets you use the handler directly:

```
=====================================
0: Back to configuration menu
1: Install artifacts of ArtifactsConfig.txt
2: Install one artifact
3: Show artifacts (configuration, cache folder, installed versions)
=====================================
Enter your selection (0-3):
```

- **Install artifacts of ArtifactsConfig.txt** - installs (or updates to the latest version) the artifacts listed in `ArtifactsConfig.txt`
  of the project. *Offline mode* checks only the local cache and downloads nothing (it ends with an error if an artifact is missing).
- **Install one artifact** - asks for the artifact name, the Bin version and the Core version (`X.Y.Z`, empty = `latest`). The artifact does
  not have to be listed in `ArtifactsConfig.txt`.
- **Show artifacts** - prints the configuration file, the root repository, the cache folder with the source it comes from (CMake parameter,
  environment variable `ARTIFACTS_HANDLER_CACHE_PATH`, `ArtifactsConfig.txt` for the host system or the default folder of the handler)
  and the required artifacts with the Bin / Core versions installed in the cache.

The project needs `ArtifactsConfig.txt` in its root folder (created by *BSP module - Configuration*). The actions are in
`Artifacts_Handler/Artifacts_Menu.cmake` and can be started without the menu:

```bash
cmake -DFUNCTION_ID="SHOW" -P CMake/HelperTools/Artifacts_Handler/Artifacts_Menu.cmake
cmake -DFUNCTION_ID="INSTALL" -DOFFLINE=ON -P CMake/HelperTools/Artifacts_Handler/Artifacts_Menu.cmake
cmake -DFUNCTION_ID="INSTALL_ONE" -DARTIFACT_NAME=ninja -DARTIFACT_BIN_VERSION=1.12.0 -DARTIFACT_CORE_VERSION=latest -P CMake/HelperTools/Artifacts_Handler/Artifacts_Menu.cmake
```

---

## ⚙️ Requirements

Following tools must be installed and available in your system's PATH:
- CMake
- Git

All other dependencies are managed by the CMake scripts themselves.

---

## 📝 Notes

- Each menu item calls a specific **CMake script** located in the `Scripts/` directory.
- The script ensures consistent execution flow, so you don’t have to manually call the CMake commands.

---

## License

This project is licensed under the [CC BY-NC](../../LICENSE.md) license.  
You are free to use, modify, and share for **non-commercial purposes** with attribution.

---