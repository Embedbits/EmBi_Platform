# EmBi_Platform Module

The EmBi_Platform module provides a unified way to initialize, structure, and manage STM32-based projects.
It automates project creation, directory setup, and BSP initialization for the selected STM32 MCU family.

---

## Contents

This module contains:

- **Artifact handling utilities** – Tools for managing and processing build artifacts (e.g., downloading, versioning, verification).
- **STM32CubeIDE project generation** – STM32CubeIDE project with the Debug / Release configurations and the debug configurations of all MCUs of the project.
- **CMake helper scripts** – A collection of helper scripts that simplify integration with CMake-based build systems.
- **Common utilities** – General-purpose tools that can be reused across RAL modules (e.g., hashing, path resolution, or configuration parsing).
- **Updater** – Tool handling necessary EmBi_Platform (STM_Template) updates.

---

## Integration

### 1. Add `EmBi_Platform` as a Git submodule

In your project's **root directory**, execute:

```bash
git submodule add <URL to EmBi_Platform GIT repository> ./EmBi_Platform
```

> **Tip:**
> It is recommended to add the submodule directly under the project root to keep paths consistent with CMake scripts.

---

### 2. Run the Setup Script

#### Windows
```bash
Setup.bat
```

#### Linux / macOS
```bash
./Setup.sh
```

The script will display a **menu with several options**. To initialize a new project, **choose the option "Configuration"** by typing its corresponding number. Several sub-options will be shown, described below.

#### Option: `Configure BSP module`

> **This has to be executed once during first project initialization or during MCU family change.**

The script will **list all available STM32 MCU families** supported by the BSP system.

Example output:
```
Available BSP Families:
[0]: STM32G4
[1]: STM32G4_Dev
[2]: STM32H5
[3]: STM32H5_Dev
[4]: STM32U5
[5]: master
Enter branch ID (numerical):
```

Enter the corresponding number of your desired MCU family (e.g., `0` for the STM32G4 family). Entries suffixed `_Dev` track the family's development branch; `master` tracks the latest unreleased BSP changes across all families and is intended for platform development/testing rather than production projects.

After the MCU family is selected, the setup script automatically:
- Initializes the **project structure** first (files which already exist are kept), so the project is complete as soon as its CMake presets appear:
  - `CMakeLists.txt` - the project root CMakeLists file. User can add pre- and post-build steps, specify required build flags and user functionality.
  - `ArtifactsConfig.txt` - the artifactory handler configuration file. User can specify required artifacts, their versions and subversion, using the syntax `<artifact_name>;<binary_version>;<handler_version>`, e.g. `ninja;1.12.1;1`, `gcc-arm-none-eabi;13.2.rel1;2`.
  - `CMakePresets.json` - the project CMake presets (the MCU presets are added at the end of the BSP configuration).
  - `Application` - the application module folder structure is generated, application main entry point header and function files are copied.
- Adds all required **BSP submodules**
- Checks out the correct **branches and commits** - every submodule follows the branch of the commit the BSP family pins
- Composes **Bsp/Mcal** from the peripheral repositories (Rcc, Gpio, ...) of the Mcal branch of the same name - or, when Mcal has no such branch, of the Mcal branch the BSP family pins, so a family can use the Mcal of another one (e.g. BSP `Releases/STM32H7RS` uses Mcal `Releases/STM32H7`)
- Updates **CMake configurations** for the selected MCU family

#### Option: `Update documents module`

This option refreshes the local copy of the Docs module content used by the project (e.g., generated/reference documentation pulled in from the platform's docs source).

#### Option: `Configure Middleware module`

> **Run this once per middleware component you want to use, and again any time you want to switch that component to a different version.**

The script first **lists all available middleware components** declared in the Middlewares catalog repository, then, once one is selected, **lists all available versions** (Git tags) of that component's own repository.

Example output:
```
[0]: Return back
[1]: FreeRTOS
[2]: u8g2
Enter middleware ID (numerical):
```
```
Available versions for 'FreeRTOS':
[0]: Latest (V10.4.3)
[1]: V10.3.1
[2]: V10.4.3
Enter version ID (numerical, 0 = Latest):
```

After both are selected, the setup script:
- Adds the component as a **Git submodule** under `Middlewares/Core/<Name>`, checked out at the selected version.
- Scaffolds a project-side handler folder `Middlewares/<Name>_Prj` (module `<Name>_Prj`, CMake library `<Name>_Prj_Lib` — distinct from the vendored component's names) the **first time only** — this is where your own glue/port code and configuration for the component goes; it is never overwritten by a later re-configuration. A project with the handler folder `Middlewares/<Name>App` of an older platform version keeps it, `<Name>_Prj` is not created next to it.
- Wires both folders into the build: `Middlewares/Middlewares.cmake` adds `Core/` and the handler folder via `add_subdirectory()`, the regenerated `Middlewares/Core/CMakeLists.txt` adds `Core/<Name>` only if that vendored folder ships its own `CMakeLists.txt`.

A component with its **own templates** (folder `Template/` at the selected version, e.g. Log, CRSF) creates and wires its handler module itself: its `CMakeLists.txt` copies `Template/Prj` into `Middlewares/<Name>_Prj` and the Hal of the handler module from `Template/Hal` into `Bsp/Hal/<Name>_Hal` the first time the project is configured (never overwritten afterwards) and adds them to the build. A component of the older structure has the template of the handler module in the folder `Example/` and creates `Middlewares/<Name>App` (e.g. ModBus, ThreadX, NetXDuo). The setup script does not scaffold the handler folder and writes no line into `Middlewares.cmake` for such a component. Exception: if the handler module contains `CoreBuild.cmake` (it builds the sources of the component itself, e.g. ThreadX, NetXDuo), the next run of the setup script adds the handler module to `Middlewares.cmake` and the component to `Middlewares/Core/CMakeLists.txt` only as a comment.

Re-running this option for an already-added component with a different version ID switches that component's `Middlewares/Core/<Name>` checkout to the newly selected version, without touching your handler folder.

#### Option: `Update Middleware module`

Updates a single, already-added middleware component to its **latest available version** — its newest Git tag, or the latest commit of its default branch if it has no tags yet. The same middleware list as above is shown first, so you can pick which component to update.

#### Option: `Module update (Updater)`

Runs the Updater tool (`CMake/Updater/Updater.cmake`), which applies update steps of EmBi_Platform to the **modules of the project** - folders in `Application`, `Bsp` and `Middlewares` with a `CMakeLists.txt` generated from the module template (header `# Template version:`); test sets in `Tests/` are not modules. Every update version is a folder in `CMake/Updater/Updates/<version>/` with one or more step scripts, executed in alphabetical order for every selected module.

| Update | Step |
|--------|------|
| `0.0.1` | Regenerates module `CMakeLists.txt` from the current template (lists parsed from the file), module specific content after the template part (e.g. test registration) is kept. |
| `0.0.2` | Fixes include directories in `target_include_directories()` - `${<Module>_PublicIncludeDirs}` / `${<Module>_PrivateIncludeDirs}` instead of the variable names (only these lines are changed). |
| `0.0.3` | Defines doxygen group of the module (`\defgroup <Module>` block inserted at the beginning of `<Module>_Types.h`, otherwise `<Module>.h`) if the files of the module use `\ingroup <Module>` and the group is not defined. |

The option asks for:
1. **Range of updates** - first and last update ID of the printed list (empty = all updates).
2. **Modules** - module IDs separated by comma (empty or `0` = all modules).
3. **Branches** of the module repositories - empty = the checked out branches only, or branch names / patterns separated by comma (`*` any characters, `?` one character), e.g. `Dev/STM32F4/*,Releases/STM32G4`. Local branches and branches of remote `origin` are matched (a local tracking branch is created when needed). Every matching branch is checked out, updated and the originally checked out branch is restored at the end. The project repository itself is updated on its checked out branch only.
4. **Mode**
   - `Dry run` (default) - changes are shown as a diff and reverted, nothing is written.
   - `Apply` - changes are kept uncommitted (checked out branches only).
   - `Apply and commit` - changes are committed with the entered message (e.g. `AB#123: Module CMakeLists updated.`), optionally pushed to `origin`.

Repositories with uncommitted changes of tracked files are skipped in `Dry run` and `Apply and commit` modes. A summary with the result for every repository and branch (up to date, changed files, commit ID) is printed at the end. Update steps are idempotent - a repeated run reports `up to date`.

The same update can be run from the command line, e.g.:

```bash
cmake -DFUNCTION_ID=UPDATE -DUPDATE_FROM_VERSION=0.0.2 -DUPDATE_BRANCHES="Dev/STM32F4/*" \
      -DUPDATE_MODE=COMMIT -DUPDATE_COMMIT_MESSAGE="AB#123: Module CMakeLists updated." \
      -P EmBi_Platform/CMake/Updater/Updater.cmake
```

All parameters are described in the header of the main functionality in `Updater.cmake`.

#### Option: `Initialize STM32CubeIDE project`

This option generates the STM32CubeIDE project of the project (`STM32CubeIDE/`): configurations `<MCU>_Debug`, `<MCU>_Release` and `<MCU>_IntegrationTest` (firmware of the integration tests without execution) of all MCUs of the project presets (CMake configured by the preset of the configuration into the build folder `Build/<MCU>_<build type>` shared with VS Code, the CMake of Setup is used), MCU settings from the MCU database of the installed STM32CubeIDE, indexer settings from `compile_commands.json` and ST-LINK debug configurations of the Debug firmware of every MCU. The projects of the cores of a multi-core MCU get their STM32CubeIDE projects too. See [Project tools](CMake/HelperTools/README.md#stm32cubeide-project-initialization). The script asks for the **project name** - the name of the STM32CubeIDE project, which is also the firmware name (`set(PROJECT_NAME ...)` of the project root `CMakeLists.txt`, firmware `<name>_<build type>.elf`, as the firmware name of the VSCode project initialization). The connected boards of this machine and of the IT agents (`ItHosts.json`) are detected and every board gets a debug configuration (`<project> <board name> (<host>) Debug` in the Debug menu of STM32CubeIDE - Debug build of the board, GDB server of the IT agent over an SSH tunnel or ST-LINK of this machine).

#### Option: `Detect connected boards (STM32CubeIDE debug configurations)`

This option detects the connected boards again and generates the debug configurations of the boards of the STM32CubeIDE project (after a board was connected, removed or renamed). See [Project tools](CMake/HelperTools/README.md#stm32cubeide-project-initialization).

#### Option: `Initialize VSCode project`

This option generates the VSCode configuration of the project (`.vscode/`): tasks for build, flashing, unit tests and integration tests, probe-rs debug configurations of the selected MCUs (firmware, attach, integration test firmware), gdb debugging of unit tests, CMake Tools / IntelliSense settings and recommended extensions. See [Project tools](CMake/HelperTools/README.md#vscode-project-initialization). The BSP module has to be configured first (the MCUs are taken from its Ral presets) - otherwise the option informs about it and offers a return to the menu.

After the MCUs of the debug configurations are selected, the script asks for the **firmware name** (without spaces and build type, empty = the current name is kept). The name is written to `set(PROJECT_NAME ...)` of the project root `CMakeLists.txt` as `<name>_${CMAKE_BUILD_TYPE}`, so the firmware is built, flashed and debugged as `<name>_<build type>.elf`.

---

## Usage

The EmBi_Platform module is intended to be used as a **support layer** within the
Embedded Abstraction framework. It does not contain any hardware-related
components itself, but provides shared functionality and development tools that other,
hardware-specific modules (Application, Bsp, Middlewares) build on.

Typical usage includes:
1. **Artifact Handling** — scripts for managing and verifying downloaded
   or cached artifacts used across the build system.
2. **CMake Integration** — helper scripts for automated setup, environment
   validation, and module registration.
3. **STM32CubeIDE Support** — generated STM32CubeIDE projects (configurations of
   all MCUs built by the CMake presets of the project, debug configurations).

> **Note:**
> The EmBi_Platform module is not required for firmware execution on target hardware,
> but it is strongly recommended for development and CI/CD workflows.

---

## Requirements

- Git 1.7.10+
- Bash (Linux/macOS) or the bundled `Setup.bat` (Windows)
- CMake 3.19+
- STM32CubeIDE 2.0.0+ (only for the STM32CubeIDE project)
- Supported host OS: Windows, Linux, macOS

---

## Project Structure

```
Project_root/
│
├── Application                   Application module
│   ├── AppCom                    Application communication interface
│   ├── AppComp                   Application components
│   ├── AppCore                   Application core handler
│   ├── AppFun                    Application functionality
│   └── AppMain                   Application main function
│
├── Bsp                           Board Support Packages
│   ├── Hal                       Hardware Abstraction Layer
│   ├── Linker                    Linker generator module
│   ├── Mcal                      Micro-Controller Abstraction Layer
│   ├── Ral                       Register Abstraction Layer
│   └── Startup                   Startup handler
│
├── Middlewares                   Middlewares module
│   ├── ThirdParty                Vendored middleware sources (added per-component as Git submodules)
│   │   ├── FreeRTOS              FreeRTOS sources, checked out at the selected version
│   │   ├── u8g2                  u8g2 sources, checked out at the selected version
│   │   └── ...
│   ├── FreeRTOS                  Project-side FreeRTOS handler (port layer, configuration)
│   ├── u8g2                      Project-side u8g2 handler (port layer, configuration)
│   ├── ...
│   └── Middlewares.cmake         Middlewares root CMake file
│
├── EmBi_Platform                 Platform root folder (this module, added as a submodule)
│   ├── CMake                     CMake build functionality
│   │   ├── ArtifactsManager      Artifacts handling module
│   │   │   ├── Artifacts.cmake   Artifacts core CMake file
│   │   │   └── README.md         Artifacts module documentation
│   │   │
│   │   ├── HelperTools           Reusable CMake helper scripts (hashing, path resolution, config parsing, etc.)
│   │   ├── Build.cmake           CMake core build script
│   │   ├── Flags.cmake           Build flags list
│   │   ├── Platform.c            Top level .c file
│   │   ├── Platform.h            Top level .h file
│   │   └── README.md             CMake component documentation
│   │
│   └── README.md                 Template documentation
│
├── STM32CubeIDE                  Generated STM32CubeIDE project (Setup - Initialize STM32CubeIDE project)
│   ├── .cproject                 Configurations <MCU>_Debug / <MCU>_Release / <MCU>_IntegrationTest (build folders Build/<configuration>)
│   ├── .project                  STM32CubeIDE project file (linked folders of the project)
│   ├── .settings                 Indexer and PATH of the configurations
│   └── Launch                    ST-LINK debug configurations of the MCUs, Boards: of the connected boards
│
├── ArtifactsConfig.txt           Artifacts configuration file
├── CMakeLists.txt                Project root CMake file
└── README.md                     Project documentation
```

---

## Notes

- The EmBi_Platform module may include external open-source utilities when necessary.
- All internal scripts are written to be platform-independent whenever possible.
- Modifications to this module should be carefully reviewed, as they may
  affect multiple modules across the build system.

---

## License

This platform is made up of components from two different sources, licensed separately:

- **Third-party components** (e.g., packages sourced from STMicroelectronics and other vendors) retain their own original licenses. Refer to each component's folder/README for details.
- **Embedbits-authored components** (EmBi_Platform itself, the CMake helper scripts, Artifact handling utilities, the Updater, and other original tooling not attributed to a third party) are licensed under the [PolyForm Noncommercial License 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0/): free to use, copy, modify and distribute for **non-commercial purposes**. **Commercial use requires a separate written license from Embedbits.**

Selected companies may be granted a free license to use Embedbits-authored components for commercial purposes under a separate written agreement. Contact nobody@embedbits.com to request one.

---

## Authors

- **Mr.Nobody** — [embedbits.com](https://embedbits.com)

Contributions are welcome for non-commercial improvements! Please open a pull request.

---

## Useful Links

- [STM32CubeIDE](https://www.st.com/en/development-tools/stm32cubeide.html)
- [Azure DevOps](https://azure.microsoft.com/en-us/services/devops/)
- [Embedbits GitHub](https://github.com/Embedbits)
- [PolyForm Noncommercial License 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0/)
