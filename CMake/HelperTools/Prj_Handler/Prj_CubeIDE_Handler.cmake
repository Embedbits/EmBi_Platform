################################################################################
#
# STM32CubeIDE project initialization CMake script.
#
# The project gets following STM32CubeIDE project:
#
# Project_root/
# │
# ...
# └── STM32CubeIDE                          (STM32CubeIDE project - File > Import > Existing Projects into
#     │                                      Workspace)
#     ├── .project                          (project <firmware name>, linked folders Application, Bsp, Build,
#     │                                      EmBi_Platform and Middlewares of the project)
#     ├── .cproject                         (configurations <MCU>_Debug, <MCU>_Release and <MCU>_IntegrationTest
#     │                                      (integration tests without execution) of all MCUs of the
#     │                                      project presets - CMake configured by the preset of the
#     │                                      configuration, build folder Build/<configuration> shared with
#     │                                      VS Code; MCU, CPU and core of the MCU database of STM32CubeIDE)
#     ├── .settings
#     │   ├── language.settings.xml         (indexer - compile_commands.json of the build folder)
#     │   └── org.eclipse.cdt.core.prefs    (PATH of the configurations starts with the folder of the CMake of
#     │                                      Setup - STM32CubeIDE does not use its own CMake)
#     └── Launch
#         ├── <project> <MCU>_Debug.launch  (debugging of the Debug firmware of the MCU, ST-LINK GDB server)
#         └── Boards                        (debugging of the connected boards - detected by the initialization and by
#             │                              Setup - Detect connected boards, nothing is detected when debugging starts)
#             ├── <name> Debug.launch       (launch group in the Debug menu: Prepare, then Session; <name> =
#             │                              <project> <board name> (<host>))
#             ├── <name> Prepare.launch     (external tool: Debug build of the board with its configuration of
#             │                              ItBoards.json, option bytes, debug server of a board of an IT agent -
#             │                              Prj_VSCode_ProbeRs.cmake DEBUG_SERVE)
#             ├── <name> Session.launch     (board of an IT agent: GDB Hardware Debugging connected to the GDB server of
#             │                              the agent behind ssh -L when Prepare prints its ready line; board of this
#             │                              machine: ST-LINK GDB server with the serial number of the probe)
#             ├── <name>.cmake              (the board for Prepare: target, MCU, host, probe, ports, probe-rs chip)
#             └── probe-rs.gdbinit          (gdb of the sessions of the boards of IT agents: kill by the packet k)
#
# The MCU of STM32CubeIDE of a preset <name>x<flash> (e.g. STM32H743xI) is the first MCU <name>?<flash>* of the MCU
# database (stm32targets.xml) of the newest STM32CubeIDE installed in a default folder or in CUBEIDE_PATH (folder
# STM32CubeIDE of an installation). The database gives the CPU, the core and the access port of the debugger.
#
# The project of a core of a multi-core MCU debugs its core (Prj_Handler CORE_PROJECTS creates the projects of the
# cores): the project of the first core downloads the Debug firmware of all cores, the projects of the other cores
# attach to the running chip without a reset - all through a shared ST-LINK.
#
# Generated files contain the mark CUBEIDE_GENERATED_MARK. Existing files without the mark (created by user or
# rewritten by STM32CubeIDE) are kept as <file>.bak. The initialization is repeated after a change of the MCUs or
# of the firmware name of the project.
#
################################################################################

# MCUs of the project presets, MCU identification of the Ral presets, firmware name, projects of the cores of a
# multi-core MCU
include("${CMAKE_CURRENT_LIST_DIR}/Prj_VSCode_Handler.cmake")

#==============================================================================#
# Global variables
#==============================================================================#

set(CUBEIDE_DIR                 "${PROJECT_ROOT_PATH}/STM32CubeIDE")
set(CUBEIDE_LAUNCH_DIR          "${CUBEIDE_DIR}/Launch")
set(CUBEIDE_BOARDS_DIR          "${CUBEIDE_LAUNCH_DIR}/Boards")
set(CUBEIDE_TEMPLATES_DIR       "${CMAKE_CURRENT_LIST_DIR}")
set(CUBEIDE_HANDLER             "${CMAKE_CURRENT_LIST_FILE}")

# Preparation of the debugging of a board (external tool of its debug configuration) and the line of the GDB server of
# an IT agent the launch group waits for before the session connects (embi-agent debug-server --server gdb)
set(CUBEIDE_PREPARE_SCRIPT      "${CMAKE_CURRENT_LIST_DIR}/Prj_VSCode_ProbeRs.cmake")
set(CUBEIDE_GDB_READY_PATTERN   "EmBi: GDB server listening on port")

# Commands of gdb of the sessions of the boards of IT agents, before the connection: the GDB server of probe-rs answers
# vKill (kill of gdb, Terminate of STM32CubeIDE) by closing the connection - Remote connection closed; without the
# multiprocess and vKill packets gdb kills by k and takes the closed connection as the end of the target
set(CUBEIDE_GDB_INIT_FILE       "${CUBEIDE_BOARDS_DIR}/probe-rs.gdbinit")
set(CUBEIDE_GDB_INIT_COMMANDS   "set remote multiprocess-feature-packet off\nset remote kill-packet off\n")

# Mark of the generated files
set(CUBEIDE_GENERATED_MARK      "Generated by EmBi_Platform Setup (STM32CubeIDE project initialization).")

# Build types of the configurations of every MCU (IntegrationTest: firmware of the integration tests of the MCU for an
# analysis, the tests are not executed - board = MCU, no boards file, no coverage, as Build_Handler BUILD)
set(CUBEIDE_BUILD_TYPES         Debug Release IntegrationTest)
set(CUBEIDE_IT_CONFIGURE_ARGS   "-DINTEGRATION_TEST_BOARD=@MCU@ -DINTEGRATION_TEST_BOARDS_FILE= -DINTEGRATION_TEST_COVERAGE=OFF")

# Hexadecimal digits of the MD5 hash of the configuration name in the numerical part of the identifiers of a
# configuration (7 digits - the value fits into a signed 32-bit integer like the identifiers of STM32CubeIDE)
set(CUBEIDE_ID_DIGITS           7)

# Function where the debugging stops after the start (the firmware starts the application in AppMain, no main)
set(CUBEIDE_STOP_AT             "AppMain")

# GDB port of the ST-LINK GDB server of the first core, a core has + CUBEIDE_GDB_PORT_STEP * <index of the core>
# (the SWV port is the GDB port + 1)
set(CUBEIDE_GDB_PORT            61234)
set(CUBEIDE_GDB_PORT_STEP       4)

# Max length of an MCU of the MCU database (one MCU has about 2 KB)
set(CUBEIDE_MCU_MAX_LENGTH      16384)

# MCU database in the folder STM32CubeIDE of an installation and the folders STM32CubeIDE of the default
# installations (Windows, Linux, macOS)
set(CUBEIDE_TARGETS_FILE        "plugins/com.st.stm32cube.ide.mcu.productdb_*/resources/board_def/stm32targets.xml")
file(TO_CMAKE_PATH "$ENV{ProgramFiles}" CUBEIDE_PROGRAM_FILES)
set(CUBEIDE_INSTALL_DIRS        "C:/ST/STM32CubeIDE_*/STM32CubeIDE"
                                "${CUBEIDE_PROGRAM_FILES}/ST/STM32CubeIDE_*/STM32CubeIDE"
                                "/opt/st/stm32cubeide_*"
                                "/Applications/STM32CubeIDE.app/Contents/Eclipse")

# Language settings of a configuration: providers of STM32CubeIDE and the compilation database of the build folder
set(CUBEIDE_LANGUAGE_SETTINGS [=[
	<configuration id="@CFG_ID@" name="@CFG_NAME@">
		<extension point="org.eclipse.cdt.core.LanguageSettingsProvider">
			<provider copy-of="extension" id="org.eclipse.cdt.ui.UserLanguageSettingsProvider"/>
			<provider-reference id="org.eclipse.cdt.core.ReferencedProjectsLanguageSettingsProvider" ref="shared-provider"/>
			<provider-reference id="org.eclipse.cdt.managedbuilder.core.MBSLanguageSettingsProvider" ref="shared-provider"/>
			<provider copy-of="extension" id="org.eclipse.cdt.managedbuilder.core.GCCBuildCommandParser"/>
			<provider class="org.eclipse.cdt.managedbuilder.internal.language.settings.providers.CompilationDatabaseParser"
			          build-parser-id="org.eclipse.cdt.managedbuilder.core.GCCBuildCommandParser"
			          cdb-path="${ProjDirPath}/../Build/@CFG_NAME@/compile_commands.json" exclude-files="false"
			          id="org.eclipse.cdt.managedbuilder.core.CompilationDatabaseParser"
			          name="Compilation Database Parser" prefer-non-shared="true"/>
			<provider copy-of="extension" id="com.st.stm32cube.ide.mcu.toolchain.armnone.setup.CrossBuiltinSpecsDetector"/>
		</extension>
	</configuration>
]=])

# Environment of a configuration: the folder of the CMake of Setup is prepended to PATH
set(CUBEIDE_ENVIRONMENT [=[
environment/project/@CFG_ID@/PATH/delimiter=@PATH_DELIMITER@
environment/project/@CFG_ID@/PATH/operation=prepend
environment/project/@CFG_ID@/PATH/value=@CMAKE_BIN_DIR@
environment/project/@CFG_ID@/append=true
environment/project/@CFG_ID@/appendContributed=true
]=])


#==============================================================================#
# Functions
#==============================================================================#

# ------------------------------------------------------------------------------
# Function: Prj_CubeIDE_WriteFile
# Description: Writes a generated file of the STM32CubeIDE project. Existing file
#              without the generated mark is kept as <file>.bak.
#
# IN_PATH    [in]: File path.
# IN_CONTENT [in]: Content with the generated mark.
# ------------------------------------------------------------------------------
function(Prj_CubeIDE_WriteFile IN_PATH IN_CONTENT)

    file(RELATIVE_PATH FILE_NAME "${PROJECT_ROOT_PATH}" "${IN_PATH}")

    if(EXISTS "${IN_PATH}")
        file(READ "${IN_PATH}" OLD_CONTENT)
        string(FIND "${OLD_CONTENT}" "${CUBEIDE_GENERATED_MARK}" MARK_POS)
        if(MARK_POS LESS 0)
            file(COPY_FILE "${IN_PATH}" "${IN_PATH}.bak")
            message("Existing ${FILE_NAME} kept as ${FILE_NAME}.bak")
        else()
            # Generated file is replaced
        endif()
    else()
        # New file
    endif()

    file(WRITE "${IN_PATH}" "${IN_CONTENT}")
    message("Generated: ${FILE_NAME}")
endfunction()


# ------------------------------------------------------------------------------
# Function: Prj_CubeIDE_GetProjectName
# Description: Name of the STM32CubeIDE project of a project folder - the
#              firmware name without the build type (the projects of the cores
#              of a multi-core MCU have <name>_<core>, the names in a workspace
#              are unique).
#
# OUT_NAME       [out]: Project name.
# IN_PROJECT_DIR [in]:  Project folder.
# ------------------------------------------------------------------------------
function(Prj_CubeIDE_GetProjectName OUT_NAME IN_PROJECT_DIR)

    Prj_VSCode_GetFirmwareName(Debug FIRMWARE "${IN_PROJECT_DIR}")

    string(REGEX REPLACE "(_Debug)?\\.elf$" "" NAME "${FIRMWARE}")

    set(${OUT_NAME} "${NAME}" PARENT_SCOPE)
endfunction()


# ------------------------------------------------------------------------------
# Function: Prj_CubeIDE_GetNumber
# Description: Numerical part of the identifiers of a configuration - the same
#              for every initialization (MD5 hash of the configuration name).
#
# OUT_NUMBER [out]: Number.
# IN_TEXT    [in]:  Configuration name.
# ------------------------------------------------------------------------------
function(Prj_CubeIDE_GetNumber OUT_NUMBER IN_TEXT)

    string(MD5 HASH "${IN_TEXT}")
    string(SUBSTRING "${HASH}" 0 ${CUBEIDE_ID_DIGITS} HASH)
    math(EXPR NUMBER "0x${HASH}")

    set(${OUT_NUMBER} ${NUMBER} PARENT_SCOPE)
endfunction()


# ------------------------------------------------------------------------------
# Function: Prj_CubeIDE_ReadTargets
# Description: Reads the MCU database of the newest installed STM32CubeIDE (the
#              newest database plugin of CUBEIDE_PATH or of the default
#              installation folders).
#
# OUT_CONTENT [out]: Content of stm32targets.xml.
# ------------------------------------------------------------------------------
function(Prj_CubeIDE_ReadTargets OUT_CONTENT)

    if(DEFINED CUBEIDE_PATH)
        file(TO_CMAKE_PATH "${CUBEIDE_PATH}" INSTALL_DIRS)
    else()
        set(INSTALL_DIRS "${CUBEIDE_INSTALL_DIRS}")
    endif()

    # <version of the database plugin>|<file>
    set(DATABASES "")

    foreach(INSTALL_DIR IN LISTS INSTALL_DIRS)
        file(GLOB TARGETS_FILES "${INSTALL_DIR}/${CUBEIDE_TARGETS_FILE}")
        foreach(TARGETS_FILE IN LISTS TARGETS_FILES)
            string(REGEX MATCH "productdb_[0-9.]+" VERSION "${TARGETS_FILE}")
            list(APPEND DATABASES "${VERSION}|${TARGETS_FILE}")
        endforeach()
    endforeach()

    if(NOT DATABASES)
        list(JOIN INSTALL_DIRS ", " INSTALL_DIRS_TEXT)
        message(FATAL_ERROR "STM32CubeIDE not found (${INSTALL_DIRS_TEXT}) - install STM32CubeIDE or enter its folder "
                            "STM32CubeIDE as CUBEIDE_PATH (cmake -DCUBEIDE_PATH=<folder> ...).")
    else()
        list(SORT DATABASES COMPARE NATURAL ORDER DESCENDING)
        list(GET DATABASES 0 DATABASE)
        string(REGEX REPLACE "^[^|]*[|]" "" TARGETS_FILE "${DATABASE}")
    endif()

    message("MCU database of STM32CubeIDE: ${TARGETS_FILE}")
    file(READ "${TARGETS_FILE}" CONTENT)

    set(${OUT_CONTENT} "${CONTENT}" PARENT_SCOPE)
endfunction()


# ------------------------------------------------------------------------------
# Function: Prj_CubeIDE_GetTarget
# Description: MCU of STM32CubeIDE of an MCU preset - the first MCU of the MCU
#              database whose name matches the preset (x = any letter of the pin
#              count) - with the CPU, the core and the access port of the core
#              of the project. Every CPU of the MCUs of STM32 has one core, the
#              index of the core of the project is the index of its CPU.
#
# IN_TARGETS       [in]:  Content of the MCU database.
# IN_MCU           [in]:  MCU preset.
# IN_CORE_INDEX    [in]:  Index of the core of the project (Prj_VSCode_GetCoreIndex).
# OUT_MCU          [out]: MCU of STM32CubeIDE.
# OUT_CPU_ID       [out]: CPU of the core.
# OUT_CORE_ID      [out]: Core in the CPU.
# OUT_ACCESS_PORT  [out]: Access port of the core.
# ------------------------------------------------------------------------------
function(Prj_CubeIDE_GetTarget IN_TARGETS IN_MCU IN_CORE_INDEX OUT_MCU OUT_CPU_ID OUT_CORE_ID OUT_ACCESS_PORT)

    string(REPLACE "x" "." NAME_REGEX "${IN_MCU}")
    string(REGEX MATCH "<mcu>[ \t\r\n]*<name>${NAME_REGEX}[^<]*</name>" MCU_START "${IN_TARGETS}")

    if("${MCU_START}" STREQUAL "")
        message(FATAL_ERROR "${IN_MCU} not found in the MCU database of STM32CubeIDE - update STM32CubeIDE.")
    else()
        string(FIND "${IN_TARGETS}" "${MCU_START}" MCU_POS)
        string(SUBSTRING "${IN_TARGETS}" ${MCU_POS} ${CUBEIDE_MCU_MAX_LENGTH} MCU_ENTRY)
        string(FIND "${MCU_ENTRY}" "</mcu>" MCU_END)
        string(SUBSTRING "${MCU_ENTRY}" 0 ${MCU_END} MCU_ENTRY)
    endif()

    string(REGEX REPLACE ".*<name>([^<]+)</name>" "\\1" MCU_NAME "${MCU_START}")

    string(REGEX MATCHALL "<cpu>[ \t\r\n]*<id>[0-9]+"  CPU_IDS      "${MCU_ENTRY}")
    string(REGEX MATCHALL "<core>[ \t\r\n]*<id>[0-9]+" CORE_IDS     "${MCU_ENTRY}")
    string(REGEX MATCHALL "<apnum>[0-9]+"              ACCESS_PORTS "${MCU_ENTRY}")

    list(LENGTH ACCESS_PORTS CORE_COUNT)

    if(IN_CORE_INDEX LESS CORE_COUNT)
        list(GET CPU_IDS      ${IN_CORE_INDEX} CPU_ID)
        list(GET CORE_IDS     ${IN_CORE_INDEX} CORE_ID)
        list(GET ACCESS_PORTS ${IN_CORE_INDEX} ACCESS_PORT)
    else()
        message(FATAL_ERROR "${MCU_NAME} of the MCU database of STM32CubeIDE has no core ${IN_CORE_INDEX} (${IN_MCU}).")
    endif()

    string(REGEX REPLACE "[^0-9]*([0-9]+)$" "\\1" CPU_ID      "${CPU_ID}")
    string(REGEX REPLACE "[^0-9]*([0-9]+)$" "\\1" CORE_ID     "${CORE_ID}")
    string(REGEX REPLACE "[^0-9]*([0-9]+)$" "\\1" ACCESS_PORT "${ACCESS_PORT}")

    set(${OUT_MCU}         "${MCU_NAME}"    PARENT_SCOPE)
    set(${OUT_CPU_ID}      "${CPU_ID}"      PARENT_SCOPE)
    set(${OUT_CORE_ID}     "${CORE_ID}"     PARENT_SCOPE)
    set(${OUT_ACCESS_PORT} "${ACCESS_PORT}" PARENT_SCOPE)
endfunction()


# ------------------------------------------------------------------------------
# Function: Prj_CubeIDE_LoadItem
# Description: Firmware of the load list of a debug configuration (JSON of
#              STM32CubeIDE, XML attribute text).
#
# OUT_ITEM      [out]: Item of the load list.
# IN_MAIN       [in]:  true - the program of the debug configuration.
# IN_PATH       [in]:  Firmware file relative to its project.
# IN_PROJECT    [in]:  Project of the firmware.
# IN_DOWNLOAD   [in]:  true - the firmware is downloaded to the chip.
# IN_SYMBOLS    [in]:  true - the symbols of the firmware are loaded.
# IN_BUILD      [in]:  true - the project is built before (false - the firmware is built by another step).
# ------------------------------------------------------------------------------
function(Prj_CubeIDE_LoadItem OUT_ITEM IN_MAIN IN_PATH IN_PROJECT IN_DOWNLOAD IN_SYMBOLS IN_BUILD)

    set(ITEM "{\"fIsFromMainTab\":${IN_MAIN},\"fPath\":\"${IN_PATH}\",\"fProjectName\":\"${IN_PROJECT}\",")
    string(APPEND ITEM "\"fPerformBuild\":${IN_BUILD},\"fDownload\":${IN_DOWNLOAD},\"fLoadSymbols\":${IN_SYMBOLS}}")
    string(REPLACE "\"" "&quot;" ITEM "${ITEM}")

    set(${OUT_ITEM} "${ITEM}" PARENT_SCOPE)
endfunction()


# ------------------------------------------------------------------------------
# Function: Prj_CubeIDE_Init
# Description: Generates the STM32CubeIDE project of the project (configurations
#              of all MCUs of the project presets, debug configurations), in the
#              project root folder also the projects of the cores of a
#              multi-core MCU (Prj_CubeIDE_InitCoreProjects).
#
# IN_FIRMWARE_NAME [in]: Firmware name (without build type) set to the project
#                        CMakeLists.txt, empty = current name is kept.
# ------------------------------------------------------------------------------
function(Prj_CubeIDE_Init IN_FIRMWARE_NAME)

    Prj_VSCode_SetFirmwareName("${IN_FIRMWARE_NAME}")

    Build_Handler_GetMcuList(MCU_LIST)
    IntegrationTesting_ReadMcuIdentification(IDENTIFIED_MCUS "${VSCODE_RAL_PRESETS_FILE}")
    Prj_CubeIDE_ReadTargets(TARGETS)

    Prj_CubeIDE_GetProjectName(CUBEIDE_PROJECT_NAME "${PROJECT_ROOT_PATH}")
    Prj_VSCode_GetFirmwareName(Debug FIRMWARE)
    Prj_CubeIDE_GetNumber(CUBEIDE_PROJECT_NUM "${CUBEIDE_PROJECT_NAME}")

    set(CUBEIDE_MARK "<!-- ${CUBEIDE_GENERATED_MARK} -->")

    # Platform root folder (Bsp, EmBi_Platform) relative to the folder STM32CubeIDE, projects of the other cores
    # of a multi-core MCU
    if(VSCODE_CORE_PROJECT)
        set(CUBEIDE_PLATFORM_LEVEL 2)
        Prj_VSCode_GetCoreProjects(OTHER_CORES)
        list(REMOVE_ITEM OTHER_CORES "${VSCODE_TARGET_CORE}")
    else()
        set(CUBEIDE_PLATFORM_LEVEL 1)
        set(OTHER_CORES "")
    endif()

    # CMake of Setup in PATH of the configurations
    get_filename_component(CMAKE_BIN_DIR "${CMAKE_COMMAND}" DIRECTORY)
    string(REPLACE ":" "\\:" CMAKE_BIN_DIR "${CMAKE_BIN_DIR}")

    if(CMAKE_HOST_WIN32)
        set(PATH_DELIMITER ";")
    else()
        set(PATH_DELIMITER ":")
    endif()

    file(READ "${CUBEIDE_TEMPLATES_DIR}/Template.cconfiguration.in" CONFIGURATION_TEMPLATE)
    file(READ "${CUBEIDE_TEMPLATES_DIR}/Template.launch.in"         LAUNCH_TEMPLATE)

    set(CUBEIDE_CONFIGURATIONS "")
    set(LANGUAGE_SETTINGS      "")
    set(ENVIRONMENT            "")
    set(LAUNCHES               "")

    foreach(MCU IN LISTS MCU_LIST)

        Prj_VSCode_GetCoreIndex(${MCU} CORE_INDEX)
        Prj_CubeIDE_GetTarget("${TARGETS}" ${MCU} ${CORE_INDEX} TARGET_MCU TARGET_CPU_ID TARGET_CORE_ID ACCESS_PORT)

        foreach(BUILD_TYPE IN LISTS CUBEIDE_BUILD_TYPES)

            set(CFG_NAME "${MCU}_${BUILD_TYPE}")

            # Build type of STM32CubeIDE (debug / release); the integration tests are a debug firmware
            if(BUILD_TYPE STREQUAL "Release")
                set(CFG_TYPE "release")
            else()
                set(CFG_TYPE "debug")
            endif()

            # Configure options after the preset
            if(BUILD_TYPE STREQUAL "IntegrationTest")
                string(CONFIGURE " ${CUBEIDE_IT_CONFIGURE_ARGS}" CFG_ARGS @ONLY)
            else()
                set(CFG_ARGS "")
            endif()

            Prj_CubeIDE_GetNumber(CFG_NUM "${CFG_NAME}")
            set(CFG_ID "com.st.stm32cube.ide.mcu.gnu.managedbuild.config.exe.${CFG_TYPE}.${CFG_NUM}")

            string(CONFIGURE "${CONFIGURATION_TEMPLATE}"    CONFIGURATION @ONLY)
            string(CONFIGURE "${CUBEIDE_LANGUAGE_SETTINGS}" CFG_LANGUAGE  @ONLY)
            string(CONFIGURE "${CUBEIDE_ENVIRONMENT}"       CFG_ENV       @ONLY)
            string(APPEND CUBEIDE_CONFIGURATIONS "${CONFIGURATION}")
            string(APPEND LANGUAGE_SETTINGS      "${CFG_LANGUAGE}")
            string(APPEND ENVIRONMENT            "${CFG_ENV}")

            if(BUILD_TYPE STREQUAL "Debug")
                set(DEBUG_CFG_ID "${CFG_ID}")
            else()
                # Debug configurations debug the Debug firmware
            endif()

        endforeach()

        # Debug configuration of the Debug firmware: a project with one core and the project of the first core
        # reset the chip and download the firmware (the first core also the firmware of the other cores), the
        # projects of the other cores attach without a reset
        set(CFG_ID                 "${DEBUG_CFG_ID}")
        set(LAUNCH_ACCESS_PORT     "${ACCESS_PORT}")
        set(LAUNCH_PROGRAM         "Build/${MCU}_Debug/${FIRMWARE}")
        set(LAUNCH_STOP_AT         "${CUBEIDE_STOP_AT}")
        set(LAUNCH_CHECK_SERIAL    "false")
        set(LAUNCH_SERIAL          "")
        set(LAUNCH_BUILD_BEFORE    2)
        math(EXPR LAUNCH_GDB_PORT "${CUBEIDE_GDB_PORT} + ${CUBEIDE_GDB_PORT_STEP} * ${CORE_INDEX}")
        math(EXPR LAUNCH_SWV_PORT "${LAUNCH_GDB_PORT} + 1")

        if(NOT VSCODE_CORE_PROJECT)
            set(LAUNCH_SHARED_STLINK  "false")
            set(LAUNCH_RESET_STRATEGY "connect_under_reset")
            set(DOWNLOAD              "true")
            set(LOAD_CORES            "")
        elseif(CORE_INDEX EQUAL 0)
            set(LAUNCH_SHARED_STLINK  "true")
            set(LAUNCH_RESET_STRATEGY "connect_under_reset")
            set(DOWNLOAD              "true")
            set(LOAD_CORES            "${OTHER_CORES}")
        else()
            set(LAUNCH_SHARED_STLINK  "true")
            set(LAUNCH_RESET_STRATEGY "no_reset")
            set(DOWNLOAD              "false")
            set(LOAD_CORES            "")
        endif()

        Prj_CubeIDE_LoadItem(LAUNCH_LOAD_LIST true "${LAUNCH_PROGRAM}" "${CUBEIDE_PROJECT_NAME}" ${DOWNLOAD} true true)

        foreach(CORE IN LISTS LOAD_CORES)
            Prj_CubeIDE_GetProjectName(CORE_PROJECT_NAME "${PLATFORM_ROOT_PATH}/${CORE}")
            Prj_VSCode_GetFirmwareName(Debug CORE_FIRMWARE "${PLATFORM_ROOT_PATH}/${CORE}")
            Prj_CubeIDE_LoadItem(CORE_ITEM false "Build/${MCU}_Debug/${CORE_FIRMWARE}" "${CORE_PROJECT_NAME}" true false
                                 true)
            string(APPEND LAUNCH_LOAD_LIST ",${CORE_ITEM}")
        endforeach()

        string(CONFIGURE "${LAUNCH_TEMPLATE}" LAUNCH @ONLY)
        list(APPEND LAUNCHES "${MCU}")
        set(LAUNCH_${MCU} "${LAUNCH}")

    endforeach()

    file(MAKE_DIRECTORY "${CUBEIDE_DIR}/.settings" "${CUBEIDE_LAUNCH_DIR}")

    file(READ "${CUBEIDE_TEMPLATES_DIR}/Template.project.in" PROJECT_TEMPLATE)
    string(CONFIGURE "${PROJECT_TEMPLATE}" PROJECT_CONTENT @ONLY)
    Prj_CubeIDE_WriteFile("${CUBEIDE_DIR}/.project" "${PROJECT_CONTENT}")

    file(READ "${CUBEIDE_TEMPLATES_DIR}/Template.cproject.in" CPROJECT_TEMPLATE)
    string(CONFIGURE "${CPROJECT_TEMPLATE}" CPROJECT_CONTENT @ONLY)
    Prj_CubeIDE_WriteFile("${CUBEIDE_DIR}/.cproject" "${CPROJECT_CONTENT}")

    set(LANGUAGE_CONTENT "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"no\"?>\n${CUBEIDE_MARK}\n")
    string(APPEND LANGUAGE_CONTENT "<project>\n${LANGUAGE_SETTINGS}</project>\n")
    Prj_CubeIDE_WriteFile("${CUBEIDE_DIR}/.settings/language.settings.xml" "${LANGUAGE_CONTENT}")

    set(PREFERENCES_CONTENT "# ${CUBEIDE_GENERATED_MARK}\neclipse.preferences.version=1\n${ENVIRONMENT}")
    Prj_CubeIDE_WriteFile("${CUBEIDE_DIR}/.settings/org.eclipse.cdt.core.prefs" "${PREFERENCES_CONTENT}")

    # Debug configurations of an earlier initialization (MCUs removed from the project) are removed
    file(GLOB OLD_LAUNCH_FILES "${CUBEIDE_LAUNCH_DIR}/*.launch")
    foreach(OLD_LAUNCH_FILE IN LISTS OLD_LAUNCH_FILES)
        file(READ "${OLD_LAUNCH_FILE}" OLD_LAUNCH)
        string(FIND "${OLD_LAUNCH}" "${CUBEIDE_GENERATED_MARK}" MARK_POS)
        if(MARK_POS LESS 0)
            # Debug configuration of the user is kept
        else()
            file(REMOVE "${OLD_LAUNCH_FILE}")
        endif()
    endforeach()

    foreach(MCU IN LISTS LAUNCHES)
        Prj_CubeIDE_WriteFile("${CUBEIDE_LAUNCH_DIR}/${CUBEIDE_PROJECT_NAME} ${MCU}_Debug.launch" "${LAUNCH_${MCU}}")
    endforeach()

    # Debug configurations of the connected boards (projects of the cores of a multi-core MCU: not supported yet)
    if(VSCODE_CORE_PROJECT)
        # No debug configurations of boards
    else()
        Prj_CubeIDE_InitBoards("${MCU_LIST}" "${TARGETS}")
    endif()

    message("")

    if(VSCODE_CORE_PROJECT)
        message("STM32CubeIDE project ${CUBEIDE_PROJECT_NAME} of the core ${VSCODE_TARGET_CORE} initialized.")
    else()
        message("STM32CubeIDE project ${CUBEIDE_PROJECT_NAME} initialized - import the folder STM32CubeIDE in "
                "STM32CubeIDE (File > Import > Existing Projects into Workspace).")
        Prj_CubeIDE_InitCoreProjects("${MCU_LIST}" "${IN_FIRMWARE_NAME}")
    endif()
endfunction()


# ------------------------------------------------------------------------------
# Function: Prj_CubeIDE_InitCoreProjects
# Description: Projects of the cores of a multi-core MCU - the STM32CubeIDE
#              project initialization of a project whose MCUs include a
#              multi-core MCU initializes the STM32CubeIDE project of every core
#              of the first multi-core MCU. Missing projects of the cores are
#              created first (Prj_Handler CORE_PROJECTS, as the VSCode project
#              initialization). The project of the first core is initialized
#              last - its debug configurations take the firmware of the other
#              cores.
#
# IN_MCU_LIST      [in]: MCUs of the project.
# IN_FIRMWARE_NAME [in]: Firmware name (empty = the names of the projects of the cores are kept).
# ------------------------------------------------------------------------------
function(Prj_CubeIDE_InitCoreProjects IN_MCU_LIST IN_FIRMWARE_NAME)

    set(MULTI_CORE_MCUS "")
    foreach(MCU IN LISTS IN_MCU_LIST)
        list(LENGTH IT_MCU_${MCU}_CORES CORE_COUNT)
        if(CORE_COUNT GREATER 1)
            list(APPEND MULTI_CORE_MCUS "${MCU}")
        else()
            # MCU with one core
        endif()
    endforeach()

    if(NOT MULTI_CORE_MCUS)
        return()
    else()
        list(GET MULTI_CORE_MCUS 0 CORES_MCU)
        set(CORES "${IT_MCU_${CORES_MCU}_CORES}")
    endif()

    message("")
    message("Multi-core MCU ${CORES_MCU} - STM32CubeIDE projects of the cores ${CORES}")

    set(MISSING_CORES "")
    foreach(CORE IN LISTS CORES)
        if(EXISTS "${PLATFORM_ROOT_PATH}/${CORE}/CMakeLists.txt")
            # Project of the core exists
        else()
            list(APPEND MISSING_CORES "${CORE}")
        endif()
    endforeach()

    if(MISSING_CORES)
        execute_process(COMMAND "${CMAKE_COMMAND}" -DFUNCTION_ID=CORE_PROJECTS
                                                   "-DMCU=${CORES_MCU}"
                                                   "-DFIRMWARE_NAME=${IN_FIRMWARE_NAME}"
                                                   -P "${VSCODE_PRJ_HANDLER}"
                        WORKING_DIRECTORY "${PROJECT_ROOT_PATH}"
                        RESULT_VARIABLE CORES_RESULT)
        if(NOT CORES_RESULT EQUAL 0)
            message(FATAL_ERROR "Projects of the cores of ${CORES_MCU} were not created.")
        else()
            # Projects of the cores created
        endif()
    else()
        # Projects of the cores exist
    endif()

    if(DEFINED CUBEIDE_PATH)
        set(CUBEIDE_PATH_ARG "-DCUBEIDE_PATH=${CUBEIDE_PATH}")
    else()
        set(CUBEIDE_PATH_ARG "")
    endif()

    list(REVERSE CORES)

    foreach(CORE IN LISTS CORES)
        if("${IN_FIRMWARE_NAME}" STREQUAL "")
            set(CORE_FIRMWARE_NAME "")
        else()
            set(CORE_FIRMWARE_NAME "${IN_FIRMWARE_NAME}_${CORE}")
        endif()
        execute_process(COMMAND "${CMAKE_COMMAND}" -DFUNCTION_ID=INIT
                                                   "-DFIRMWARE_NAME=${CORE_FIRMWARE_NAME}"
                                                   ${CUBEIDE_PATH_ARG}
                                                   -P "${CUBEIDE_HANDLER}"
                        WORKING_DIRECTORY "${PLATFORM_ROOT_PATH}/${CORE}"
                        RESULT_VARIABLE CORE_RESULT)
        if(NOT CORE_RESULT EQUAL 0)
            message(FATAL_ERROR "STM32CubeIDE initialization failed for the project of the core ${CORE}.")
        else()
            # STM32CubeIDE project of the core initialized
        endif()
    endforeach()
endfunction()


# ------------------------------------------------------------------------------
# Function: Prj_CubeIDE_XmlText
# Description: Text of an XML attribute value (&, <, >, " and new lines escaped).
#
# OUT_TEXT [out]: Escaped text.
# IN_TEXT  [in]:  Text.
# ------------------------------------------------------------------------------
function(Prj_CubeIDE_XmlText OUT_TEXT IN_TEXT)

    string(REPLACE "&"  "&amp;"  TEXT "${IN_TEXT}")
    string(REPLACE "<"  "&lt;"   TEXT "${TEXT}")
    string(REPLACE ">"  "&gt;"   TEXT "${TEXT}")
    string(REPLACE "\"" "&quot;" TEXT "${TEXT}")
    string(REPLACE "\n" "&#10;"  TEXT "${TEXT}")

    set(${OUT_TEXT} "${TEXT}" PARENT_SCOPE)
endfunction()


# ------------------------------------------------------------------------------
# Function: Prj_CubeIDE_InitBoards
# Description: Debug configurations of the connected boards (CUBEIDE_BOARDS_DIR): the boards of this machine and of
#              the IT agents of ItHosts.json are detected (the detection of VS Code - ItBoards.json is updated) and
#              every board of a single-core MCU of the project gets the launch group <name> Debug (Debug menu) with
#              the external tool <name> Prepare and the debug session <name> Session, <name> = <project> <board
#              name> (<host>), the serial number of the probe is added to the host when two boards have one name.
#              Prepare builds the Debug firmware of the board (Prj_VSCode_ProbeRs.cmake DEBUG_SERVE with the board
#              file <name>.cmake) and writes its option bytes; a board of an IT agent: it starts the GDB server of
#              the agent (embi-agent debug-server --server gdb behind ssh -L) and the session (GDB Hardware Debugging)
#              connects when Prepare prints the ready line - the session resets the chip, loads the firmware, resets
#              it again and stops at CUBEIDE_STOP_AT; a board of this machine: the session (ST-LINK GDB server with
#              the serial number of the probe) starts when Prepare ends. Debug configurations of an earlier detection
#              are removed. Nothing is detected when a debug configuration starts.
#
# IN_MCU_LIST [in]: MCUs of the project.
# IN_TARGETS  [in]: Content of the MCU database of STM32CubeIDE.
# ------------------------------------------------------------------------------
function(Prj_CubeIDE_InitBoards IN_MCU_LIST IN_TARGETS)

    Prj_CubeIDE_GetProjectName(CUBEIDE_PROJECT_NAME "${PROJECT_ROOT_PATH}")
    Prj_VSCode_GetFirmwareName(Debug FIRMWARE)

    set(CUBEIDE_MARK   "<!-- ${CUBEIDE_GENERATED_MARK} -->")
    set(LAUNCH_STOP_AT "${CUBEIDE_STOP_AT}")

    message("")
    message("Detection of the connected boards (this machine and the IT agents of ItHosts.json)")

    Prj_VSCode_DetectTargets(TARGETS_CNT)
    Prj_VSCode_GetFailedHosts(FAILED_TEXT)

    if("${FAILED_TEXT}" STREQUAL "")
        # The detection of every IT agent was done
    else()
        string(STRIP "${FAILED_TEXT}" FAILED_TEXT)
        message("${FAILED_TEXT}")
    endif()

    # Debug configurations of the boards of an earlier detection are removed (files of the user are kept)
    file(GLOB OLD_BOARD_FILES "${CUBEIDE_BOARDS_DIR}/*.launch" "${CUBEIDE_BOARDS_DIR}/*.cmake")
    foreach(OLD_BOARD_FILE IN LISTS OLD_BOARD_FILES)
        file(READ "${OLD_BOARD_FILE}" OLD_CONTENT)
        string(FIND "${OLD_CONTENT}" "${CUBEIDE_GENERATED_MARK}" MARK_POS)
        if(MARK_POS LESS 0)
            # File of the user is kept
        else()
            file(REMOVE "${OLD_BOARD_FILE}")
        endif()
    endforeach()

    file(MAKE_DIRECTORY "${CUBEIDE_BOARDS_DIR}")

    # gdb commands of the sessions of the boards of IT agents
    Prj_CubeIDE_WriteFile("${CUBEIDE_GDB_INIT_FILE}" "# ${CUBEIDE_GENERATED_MARK}\n${CUBEIDE_GDB_INIT_COMMANDS}")
    Prj_CubeIDE_XmlText(SESSION_GDB_INIT "${CUBEIDE_GDB_INIT_FILE}")

    file(READ "${CUBEIDE_TEMPLATES_DIR}/Template_BoardGroup.launch.in"   GROUP_TEMPLATE)
    file(READ "${CUBEIDE_TEMPLATES_DIR}/Template_BoardPrepare.launch.in" PREPARE_TEMPLATE)
    file(READ "${CUBEIDE_TEMPLATES_DIR}/Template_BoardSession.launch.in" SESSION_TEMPLATE)
    file(READ "${CUBEIDE_TEMPLATES_DIR}/Template.launch.in"              STLINK_TEMPLATE)

    Prj_CubeIDE_XmlText(PREPARE_LOCATION  "${CMAKE_COMMAND}")
    Prj_CubeIDE_XmlText(PREPARE_DIRECTORY "${PROJECT_ROOT_PATH}")

    set(NAMES      "")
    set(BOARDS_CNT 0)

    set(TARGET_INDEXES "")
    if(TARGETS_CNT GREATER 0)
        math(EXPR TARGETS_LAST "${TARGETS_CNT} - 1")
        foreach(TARGET_IDX RANGE ${TARGETS_LAST})
            list(APPEND TARGET_INDEXES ${TARGET_IDX})
        endforeach()
    else()
        # No connected board
    endif()

    foreach(TARGET_IDX IN LISTS TARGET_INDEXES)

        set(BOARD "${IT_TARGET_${TARGET_IDX}_BOARD}")
        set(HOST  "${IT_TARGET_${TARGET_IDX}_HOST}")
        set(LABEL "${IT_TARGET_${TARGET_IDX}_LABEL}")
        set(PROBE "${IT_TARGET_${TARGET_IDX}_PROBE}")
        string(REGEX REPLACE "^.*:" "" SERIAL "${PROBE}")
        string(REGEX REPLACE "_IntegrationTest$" "" MCU "${IT_TARGET_${TARGET_IDX}_PRESET}")
        list(LENGTH IT_MCU_${MCU}_CORES CORE_COUNT)

        if("${LABEL}" STREQUAL "")
            set(LABEL "${BOARD}")
        else()
            # Name of the board of the board configuration
        endif()

        if(NOT "${MCU}" IN_LIST IN_MCU_LIST)
            message("  ${LABEL} (${HOST}): ${BOARD} is no board of an MCU of this project - no debug configuration")
            continue()
        elseif(CORE_COUNT GREATER 1)
            message("  ${LABEL} (${HOST}): multi-core MCU ${MCU} - no debug configuration (not supported yet)")
            continue()
        else()
            # Board of a single-core MCU of the project
        endif()

        # Name of the debug configurations (characters not allowed in file names replaced)
        set(NAME "${CUBEIDE_PROJECT_NAME} ${LABEL} (${HOST})")
        string(REGEX REPLACE "[\\\\/:*?\"<>|]" "_" NAME "${NAME}")
        if("${NAME}" IN_LIST NAMES)
            set(NAME "${CUBEIDE_PROJECT_NAME} ${LABEL} (${HOST} ${SERIAL})")
            string(REGEX REPLACE "[\\\\/:*?\"<>|]" "_" NAME "${NAME}")
        else()
            # The first board of the name
        endif()
        list(APPEND NAMES "${NAME}")

        # Board file of Prepare: the target of the detection (its text without the holder of the probe now)
        set(IT_TARGET_${TARGET_IDX}_MCU "${MCU}")
        if("${HOST}" STREQUAL "${IT_LOCAL_HOST}")
            set(IT_TARGET_${TARGET_IDX}_TEXT "${BOARD} - ${LABEL}")
            set(DEBUG_SERVER none)
        else()
            set(IT_TARGET_${TARGET_IDX}_TEXT "${BOARD} - ${LABEL} @ ${HOST}")
            set(DEBUG_SERVER gdb)
        endif()

        Prj_VSCode_GetDebugTarget(${TARGET_IDX} "${CUBEIDE_GENERATED_MARK}" TARGET_CONTENT LOCAL_PORT)

        if("${DEBUG_SERVER}" STREQUAL "gdb")
            IntegrationTesting_ProvideProbeRs(VSCODE_PROBE_RS "${PROJECT_ROOT_PATH}" "${MCU}")
            Prj_VSCode_GetChip(${MCU} CHIP)
            string(APPEND TARGET_CONTENT "set(DEBUG_CHIP          [==[${CHIP}]==])\n")
        else()
            # The ST-LINK GDB server of STM32CubeIDE takes the MCU of the configuration
        endif()

        set(TARGET_FILE "${CUBEIDE_BOARDS_DIR}/${NAME}.cmake")
        Prj_CubeIDE_WriteFile("${TARGET_FILE}" "${TARGET_CONTENT}")

        # Debug firmware of the board: its build folder (Build/<MCU>_Debug_<board>), the configuration Debug of its MCU
        Build_Handler_Get_BoardBuild("${BOARD}" Debug BOARD_MCU BOARD_PRESET BOARD_BUILD_DIR)
        file(RELATIVE_PATH BOARD_BUILD_DIR "${PROJECT_ROOT_PATH}" "${BOARD_BUILD_DIR}")
        set(LAUNCH_PROGRAM "${BOARD_BUILD_DIR}/${FIRMWARE}")
        Prj_CubeIDE_GetNumber(CFG_NUM "${MCU}_Debug")
        set(CFG_ID "com.st.stm32cube.ide.mcu.gnu.managedbuild.config.exe.debug.${CFG_NUM}")

        # Prepare (arguments quoted for the external tool)
        set(ARGUMENTS "")
        foreach(ARG IN ITEMS -DFUNCTION_ID=DEBUG_SERVE
                             -DBUILD=ON
                             -DDEBUG_SERVER=${DEBUG_SERVER}
                             "-DDEBUG_TARGET_FILE=${TARGET_FILE}"
                             -P
                             "${CUBEIDE_PREPARE_SCRIPT}")
            string(APPEND ARGUMENTS " \"${ARG}\"")
        endforeach()
        string(STRIP "${ARGUMENTS}" ARGUMENTS)
        Prj_CubeIDE_XmlText(PREPARE_ARGUMENTS "${ARGUMENTS}")
        string(CONFIGURE "${PREPARE_TEMPLATE}" PREPARE @ONLY)

        # Session
        if("${DEBUG_SERVER}" STREQUAL "gdb")
            set(SESSION_PORT ${LOCAL_PORT})
            set(INIT_COMMANDS "monitor reset halt\nload \"${PROJECT_ROOT_PATH}/${LAUNCH_PROGRAM}\"\n")
            string(APPEND INIT_COMMANDS "monitor reset halt\nmaintenance flush register-cache")
            Prj_CubeIDE_XmlText(SESSION_INIT_COMMANDS "${INIT_COMMANDS}")
            string(CONFIGURE "${SESSION_TEMPLATE}" SESSION @ONLY)
            Prj_CubeIDE_XmlText(READY_PATTERN "${CUBEIDE_GDB_READY_PATTERN}")
            set(GROUP_PREPARE_ACTION "OUTPUT_REGEXP")
            set(GROUP_PREPARE_PARAM  "<stringAttribute key=\"org.eclipse.debug.core.launchGroup.0.actionParam\" ")
            string(APPEND GROUP_PREPARE_PARAM "value=\"${READY_PATTERN}\"/>\n")
        else()
            Prj_CubeIDE_GetTarget("${IN_TARGETS}" ${MCU} 0 TARGET_MCU TARGET_CPU_ID TARGET_CORE_ID LAUNCH_ACCESS_PORT)
            set(LAUNCH_GDB_PORT       ${LOCAL_PORT})
            math(EXPR LAUNCH_SWV_PORT "${LOCAL_PORT} + 1")
            set(LAUNCH_SHARED_STLINK  "false")
            set(LAUNCH_RESET_STRATEGY "connect_under_reset")
            set(LAUNCH_CHECK_SERIAL   "true")
            set(LAUNCH_SERIAL         "${SERIAL}")
            set(LAUNCH_BUILD_BEFORE   0)
            Prj_CubeIDE_LoadItem(LAUNCH_LOAD_LIST true "${LAUNCH_PROGRAM}" "${CUBEIDE_PROJECT_NAME}" true true false)
            string(CONFIGURE "${STLINK_TEMPLATE}" SESSION @ONLY)
            set(GROUP_PREPARE_ACTION "WAIT_FOR_TERMINATION")
            set(GROUP_PREPARE_PARAM  "")
        endif()

        # Launch group
        Prj_CubeIDE_XmlText(GROUP_PREPARE_NAME "${NAME} Prepare")
        Prj_CubeIDE_XmlText(GROUP_SESSION_NAME "${NAME} Session")
        string(CONFIGURE "${GROUP_TEMPLATE}" GROUP @ONLY)

        Prj_CubeIDE_WriteFile("${CUBEIDE_BOARDS_DIR}/${NAME} Prepare.launch" "${PREPARE}")
        Prj_CubeIDE_WriteFile("${CUBEIDE_BOARDS_DIR}/${NAME} Session.launch" "${SESSION}")
        Prj_CubeIDE_WriteFile("${CUBEIDE_BOARDS_DIR}/${NAME} Debug.launch"   "${GROUP}")

        message("  ${LABEL} (${HOST}): debug configuration \"${NAME} Debug\"")
        math(EXPR BOARDS_CNT "${BOARDS_CNT} + 1")

    endforeach()

    if(BOARDS_CNT EQUAL 0)
        message("No connected board of a single-core MCU of this project - no debug configuration of a board.")
    else()
        message("Debug configurations of ${BOARDS_CNT} boards (Debug menu of STM32CubeIDE, Launch/Boards) - detect "
                "the boards again after a change (Setup - Detect connected boards).")
    endif()
endfunction()


# ------------------------------------------------------------------------------
# Function: Prj_CubeIDE_Boards
# Description: Setup - Detect connected boards: the debug configurations of the connected boards of the STM32CubeIDE
#              project are generated again (Prj_CubeIDE_InitBoards).
# ------------------------------------------------------------------------------
function(Prj_CubeIDE_Boards)

    if(EXISTS "${CUBEIDE_DIR}/.project")
        # STM32CubeIDE project initialized
    else()
        message(FATAL_ERROR "No STM32CubeIDE project in ${CUBEIDE_DIR} - initialize it first (Setup - Initialize "
                            "STM32CubeIDE project).")
    endif()

    Build_Handler_GetMcuList(MCU_LIST)
    IntegrationTesting_ReadMcuIdentification(IDENTIFIED_MCUS "${VSCODE_RAL_PRESETS_FILE}")
    Prj_CubeIDE_ReadTargets(TARGETS)

    Prj_CubeIDE_InitBoards("${MCU_LIST}" "${TARGETS}")
endfunction()


#==============================================================================#
# Main functionality
#
# If the script is executed in script mode ( -P ), execution is started with
# first direct code out of function, thus functions execution has to be
# triggered.
#
# Example:
# cmake -DFUNCTION_ID="INIT" [-DFIRMWARE_NAME=Fw] [-DCUBEIDE_PATH=<dir>] -P Prj_CubeIDE_Handler.cmake
#   : Generate the STM32CubeIDE project (and the projects of the cores of a multi-core MCU), CUBEIDE_PATH = folder
#     STM32CubeIDE of an installation of STM32CubeIDE (default: the newest one of the default folders)
# cmake -DFUNCTION_ID="BOARDS" [-DCUBEIDE_PATH=<dir>] -P Prj_CubeIDE_Handler.cmake
#   : Detect the connected boards and generate the debug configurations of the boards of the STM32CubeIDE project
#==============================================================================#
if(CMAKE_SCRIPT_MODE_FILE AND
   CMAKE_SCRIPT_MODE_FILE STREQUAL CMAKE_CURRENT_LIST_FILE)

    if("${FUNCTION_ID}" STREQUAL "INIT")
        Prj_CubeIDE_Init("${FIRMWARE_NAME}")
    elseif("${FUNCTION_ID}" STREQUAL "BOARDS")
        Prj_CubeIDE_Boards()
    else()
        message(FATAL_ERROR "Unknown FUNCTION_ID '${FUNCTION_ID}' (INIT, BOARDS).")
    endif()

else()
    # Included by another script - functions only
endif()
