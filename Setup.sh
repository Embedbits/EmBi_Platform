#!/bin/bash
cd "$(dirname "$0")" || exit 1

pause() {
    read -n 1 -s -r -p "Press any key to continue . . ."
    echo
}

menu() {
    clear
    echo "====================================="
    echo "0: Exit"
    echo "1. Add module"
    echo "2: Add module component"
    echo "3: Add module CMake file"
    echo "4: Add tests to existing module"
    echo "5: Configuration"
    echo "6: Build"
    echo "7: Tests"
    echo "8: Documentation"
    echo "====================================="
    read -p "Enter your selection (0-8): " choice
    case "$choice" in
        0) end ;;
        1) run_init_module ;;
        2) run_add_component ;;
        3) run_init_module_cmake ;;
        4) run_init_tests ;;
        5) initialization ;;
        6) run_build ;;
        7) run_tests ;;
        8) run_docs ;;
        *)
            echo "Incorrect selection. Try again."
            pause
            menu
            ;;
    esac
}

run_init_module() {
    clear
    read -p "Enter your module name: " MODULE_NAME
    read -p "Enter path to your module (relative to project root): " MODULE_PATH
    cmake -DMODULE_INIT_MODULE_PATH="$MODULE_PATH" -DMODULE_INIT_MODULE_NAME="$MODULE_NAME" -P CMake/HelperTools/SwModule_Handler/ModuleInit.cmake
    pause
    menu
}

run_add_component() {
    clear
    read -p "Enter your component name: " COMPONENT_NAME
    read -p "Enter your module name: " MODULE_NAME
    read -p "Enter path to your module (relative to project root): " MODULE_PATH
    cmake -DCOMPONENT_INIT_MODULE_PATH="$MODULE_PATH" -DCOMPONENT_INIT_MODULE_NAME="$MODULE_NAME" -DCOMPONENT_INIT_COMPONENT_NAME="$COMPONENT_NAME" -P CMake/HelperTools/SwModule_Handler/ModuleComponentInit.cmake
    pause
    menu
}

run_init_module_cmake() {
    clear
    read -p "Enter your module name: " MODULE_NAME
    read -p "Enter path to your module (relative to project root): " MODULE_PATH
    echo "Initializing module CMake file..."
    cmake -DCMAKE_INIT_MODULE_PATH="$MODULE_PATH" -DCMAKE_INIT_MODULE_NAME="$MODULE_NAME" -P CMake/HelperTools/SwModule_Handler/ModuleCmakeInit.cmake
    pause
    menu
}

run_init_tests() {
    clear
    read -p "Enter your module name: " MODULE_NAME
    read -p "Enter path to your module (relative to project root): " MODULE_PATH
    read -p "Enter test types (UT, IT, ALL - default ALL): " TEST_TYPES
    echo "Initializing module tests..."
    cmake -DTEST_INIT_MODULE_PATH="$MODULE_PATH" -DTEST_INIT_MODULE_NAME="$MODULE_NAME" -DTEST_INIT_TYPES="${TEST_TYPES:-ALL}" -P CMake/HelperTools/Test_Handler/TestInit.cmake
    pause
    menu
}

initialization() {
    clear
    echo "====================================="
    echo "0: Back to main menu"
    echo "1: BSP module - Configuration"
    echo "2: BSP module - Update version"
    echo "3: Middleware module - Configuration"
    echo "4: Middleware module - Update version"
    echo "5: Documents module - Configuration"
    echo "6: Module update (Updater)"
    echo "7: Artifacts (artifacts handler)"
    echo "8: STM32CubeIDE project initialization"
    echo "9: VSCode project initialization"
    echo "10: Detect connected boards (STM32CubeIDE debug configurations)"
    echo "====================================="
    read -p "Enter your selection (0-10): " choice
    case "$choice" in
        0) menu ;;
        1) run_bsp_config ;;
        2) run_bsp_update ;;
        3) run_mw_config ;;
        4) run_mw_update ;;
        5) run_docs_init ;;
        6) run_module_update ;;
        7) artifacts_menu ;;
        8) run_init_cubeide ;;
        9) run_init_vscode ;;
        10) run_detect_boards ;;
        *)
            echo "Incorrect selection. Try again."
            pause
            initialization
            ;;
    esac
}

run_detect_boards() {
    clear
    # Boards of this machine and of the IT agents of ItHosts.json - debug configurations of the STM32CubeIDE project
    cmake -DFUNCTION_ID="BOARDS" -P CMake/HelperTools/Prj_Handler/Prj_CubeIDE_Handler.cmake
    pause
    initialization
}

run_init_cubeide() {
    clear
    # Configurations of the MCUs come from the Ral presets of the BSP module
    if [ ! -f "../Bsp/Ral/RalPresets.json" ]; then
        echo "BSP module is not initialized yet - run \"BSP module - Configuration\" first."
        read -p "Return to the configuration menu (Y/n): " RETURN_ANSWER
        if [ "$RETURN_ANSWER" != "n" ] && [ "$RETURN_ANSWER" != "N" ]; then
            initialization
            return
        fi
    fi
    cmake -DFUNCTION_ID="FIRMWARE_NAME" -P CMake/HelperTools/Prj_Handler/Prj_VSCode_Handler.cmake
    read -p "Enter project name - also the firmware name <name>_<build type>.elf (without spaces, empty = keep current): " FIRMWARE_NAME
    cmake -DFUNCTION_ID="INIT" -DFIRMWARE_NAME="$FIRMWARE_NAME" -P CMake/HelperTools/Prj_Handler/Prj_CubeIDE_Handler.cmake
    pause
    initialization
}

run_init_vscode() {
    clear
    # MCUs and debug configurations come from the Ral presets of the BSP module
    if [ ! -f "../Bsp/Ral/RalPresets.json" ]; then
        echo "BSP module is not initialized yet - run \"BSP module - Configuration\" first."
        read -p "Return to the configuration menu (Y/n): " RETURN_ANSWER
        if [ "$RETURN_ANSWER" != "n" ] && [ "$RETURN_ANSWER" != "N" ]; then
            initialization
            return
        fi
    fi
    cmake -DFUNCTION_ID="MCU_LIST" -P CMake/HelperTools/Prj_Handler/Prj_VSCode_Handler.cmake
    read -p "Enter MCU IDs of debug configurations (separated by comma, 0 = all):" MCU_IDS
    cmake -DFUNCTION_ID="FIRMWARE_NAME" -P CMake/HelperTools/Prj_Handler/Prj_VSCode_Handler.cmake
    read -p "Enter firmware name (without spaces and build type, empty = keep current): " FIRMWARE_NAME
    cmake -DFUNCTION_ID="INIT" -DMCU_IDS="$MCU_IDS" -DFIRMWARE_NAME="$FIRMWARE_NAME" -P CMake/HelperTools/Prj_Handler/Prj_VSCode_Handler.cmake
    # The generated configuration needs VSCode extensions - installation of the missing ones is offered
    MISSING_EXTENSIONS=$(cmake -DFUNCTION_ID="EXTENSIONS_CHECK" -P CMake/HelperTools/Prj_Handler/Prj_VSCode_Handler.cmake | tr -d '\r')
    if [ -n "$MISSING_EXTENSIONS" ]; then
        echo ""
        echo "Missing VSCode extensions:"
        echo "$MISSING_EXTENSIONS"
        read -p "Install the missing extensions now (Y/n): " INSTALL_ANSWER
        if [ "$INSTALL_ANSWER" != "n" ] && [ "$INSTALL_ANSWER" != "N" ]; then
            cmake -DFUNCTION_ID="EXTENSIONS_INSTALL" -P CMake/HelperTools/Prj_Handler/Prj_VSCode_Handler.cmake
        fi
    fi
    pause
    initialization
}

run_bsp_config() {
    clear
    cmake -DFUNCTION_ID="BRANCH_LIST" -P CMake/HelperTools/Bsp_Handler/Bsp_ModuleHandler.cmake
    read -p "Enter branch ID (numerical): " BRANCH_ID
    cmake -DFUNCTION_ID="BSP_CONFIG" -DBRANCH_ID="$BRANCH_ID" -P CMake/HelperTools/Bsp_Handler/Bsp_ModuleHandler.cmake
    pause
    initialization
}

run_bsp_update() {
    clear
    cmake -DFUNCTION_ID="BSP_UPDATE" -P CMake/HelperTools/Bsp_Handler/Bsp_ModuleHandler.cmake
    pause
    initialization
}

# Project of the middleware - asked only when the platform root folder has more projects (projects of the cores)
select_mw_project() {
    MW_PROJECT_ARG=""
    MW_PROJECTS=$(cmake -DFUNCTION_ID="PROJECT_LIST" -P CMake/HelperTools/Mw_Handler/Mw_ModuleHandler.cmake | tr -d '\r')
    if [ -z "$MW_PROJECTS" ]; then
        return 0
    fi
    echo "$MW_PROJECTS"
    read -p "Enter project ID (numerical): " PROJECT_ID
    if [ -z "$PROJECT_ID" ] || [ "$PROJECT_ID" = "0" ]; then
        return 1
    fi
    MW_PROJECT_ARG="-DPROJECT_ID=$PROJECT_ID"
}

run_mw_config() {
    clear
    if ! select_mw_project; then
        initialization
        return
    fi
    cmake -DFUNCTION_ID="MODULE_LIST" -P CMake/HelperTools/Mw_Handler/Mw_ModuleHandler.cmake
    read -p "Enter middleware ID (numerical): " MODULE_ID
    if [ -z "$MODULE_ID" ] || [ "$MODULE_ID" = "0" ]; then
        initialization
        return
    fi
    cmake -DFUNCTION_ID="VERSION_LIST" -DMODULE_ID="$MODULE_ID" -P CMake/HelperTools/Mw_Handler/Mw_ModuleHandler.cmake
    read -p "Enter version ID (numerical, 0 = Latest): " VERSION_ID
    VERSION_ID="${VERSION_ID:-0}"
    cmake -DFUNCTION_ID="MW_CONFIG" $MW_PROJECT_ARG -DMODULE_ID="$MODULE_ID" -DVERSION_ID="$VERSION_ID" -P CMake/HelperTools/Mw_Handler/Mw_ModuleHandler.cmake
    pause
    initialization
}

run_mw_update() {
    clear
    if ! select_mw_project; then
        initialization
        return
    fi
    cmake -DFUNCTION_ID="MODULE_LIST" -P CMake/HelperTools/Mw_Handler/Mw_ModuleHandler.cmake
    read -p "Enter middleware ID to update (numerical): " MODULE_ID
    if [ -z "$MODULE_ID" ] || [ "$MODULE_ID" = "0" ]; then
        initialization
        return
    fi
    cmake -DFUNCTION_ID="MW_UPDATE" $MW_PROJECT_ARG -DMODULE_ID="$MODULE_ID" -P CMake/HelperTools/Mw_Handler/Mw_ModuleHandler.cmake
    pause
    initialization
}

run_docs_init() {
    clear
    cmake -DFUNCTION_ID="DOCS_LIST" -P CMake/HelperTools/Bsp_Handler/Bsp_ModuleHandler.cmake
    read -p "Enter branch ID (numerical): " BRANCH_ID
    cmake -DFUNCTION_ID="DOCS_INIT" -DBRANCH_ID="$BRANCH_ID" -P CMake/HelperTools/Bsp_Handler/Bsp_ModuleHandler.cmake
    pause
    initialization
}

run_build() {
    clear
    cmake -DFUNCTION_ID="MCU_LIST" -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
    read -p "Enter MCU ID (numerical): " MCU_ID
    if [ -z "$MCU_ID" ] || [ "$MCU_ID" = "0" ]; then
        menu
        return
    fi
    read -p "Enter build type (1: Debug, 2: Release, 3: Integration test binaries - default Debug): " BUILD_TYPE_ID
    BUILD_TYPE="Debug"
    TEST_ID="0"
    if [ "$BUILD_TYPE_ID" = "2" ]; then
        BUILD_TYPE="Release"
    elif [ "$BUILD_TYPE_ID" = "3" ]; then
        # Firmware of the integration tests of the MCU without execution - the test sets are known after the configuration
        BUILD_TYPE="IntegrationTest"
        if ! cmake -DFUNCTION_ID="IT_BUILD_SET_LIST" -DMCU_ID="$MCU_ID" -P CMake/HelperTools/Build_Handler/Build_Handler.cmake; then
            pause
            menu
            return
        fi
        read -p "Enter test set ID (numerical, 0 = All test sets): " TEST_ID
        TEST_ID="${TEST_ID:-0}"
    fi
    cmake -DFUNCTION_ID="BUILD" -DMCU_ID="$MCU_ID" -DBUILD_TYPE="$BUILD_TYPE" -DTEST_ID="$TEST_ID" -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
    pause
    menu
}

run_docs() {
    clear
    cmake -DFUNCTION_ID="MCU_LIST" -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
    read -p "Enter MCU ID (numerical): " MCU_ID
    if [ -z "$MCU_ID" ] || [ "$MCU_ID" = "0" ]; then
        menu
        return
    fi
    cmake -DFUNCTION_ID="DOCS" -DMCU_ID="$MCU_ID" -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
    pause
    menu
}

run_tests() {
    clear
    echo "====================================="
    echo "0: Back to main menu"
    echo "1: Unit tests"
    echo "2: Integration tests"
    echo "3: Coverage of the last unit tests"
    echo "4: Coverage of the last integration tests"
    echo "====================================="
    read -p "Enter your selection (0-4): " choice
    case "$choice" in
        0) menu; return ;;
        1) TEST_TYPE="UT" ;;
        2) TEST_TYPE="IT" ;;
        3) run_tests_coverage "UT"; return ;;
        4) run_tests_coverage "IT"; return ;;
        *)
            echo "Incorrect selection. Try again."
            pause
            run_tests
            return
            ;;
    esac
    clear
    cmake -DFUNCTION_ID="TEST_TARGET_LIST" -DTEST_TYPE="$TEST_TYPE" -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
    if [ "$TEST_TYPE" = "UT" ]; then
        read -p "Enter MCU ID (numerical): " TARGET_ID
    else
        read -p "Enter board ID (numerical): " TARGET_ID
    fi
    if [ -z "$TARGET_ID" ] || [ "$TARGET_ID" = "0" ]; then
        run_tests
        return
    fi
    # Unit tests: the code coverage is always created and printed at the end. Integration tests: the firmware with the
    # coverage is bigger (it does not fit into the flash of small devices) and slower, so it is asked for.
    if [ "$TEST_TYPE" = "UT" ]; then
        TEST_COVERAGE="ON"
    else
        TEST_COVERAGE="OFF"
        read -p "Code coverage of the tests (y/N): " COVERAGE_ANSWER
        case "$COVERAGE_ANSWER" in
            [yY]*) TEST_COVERAGE="ON" ;;
        esac
    fi
    if ! cmake -DFUNCTION_ID="TEST_BUILD" -DTEST_TYPE="$TEST_TYPE" -DTARGET_ID="$TARGET_ID" -DTEST_COVERAGE="$TEST_COVERAGE" -P CMake/HelperTools/Build_Handler/Build_Handler.cmake; then
        pause
        menu
        return
    fi
    read -p "Enter test set ID (numerical, 0 = All test sets): " TEST_ID
    TEST_ID="${TEST_ID:-0}"
    while true; do
        cmake -DFUNCTION_ID="TEST_RUN" -DTEST_TYPE="$TEST_TYPE" -DTARGET_ID="$TARGET_ID" -DTEST_ID="$TEST_ID" -DTEST_COVERAGE="$TEST_COVERAGE" -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
        # The firmware is already built - next test sets of the same target run without the build
        echo
        read -p "Continue with testing (Y/n): " CONTINUE_ANSWER
        if [ "$CONTINUE_ANSWER" = "n" ] || [ "$CONTINUE_ANSWER" = "N" ]; then
            break
        fi
        cmake -DFUNCTION_ID="TEST_SET_LIST" -DTEST_TYPE="$TEST_TYPE" -DTARGET_ID="$TARGET_ID" -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
        read -p "Enter test set ID (numerical, 0 = All test sets): " TEST_ID
        TEST_ID="${TEST_ID:-0}"
    done
    run_tests
}

run_tests_coverage() {
    TEST_TYPE="$1"
    clear
    cmake -DFUNCTION_ID="TEST_TARGET_LIST" -DTEST_TYPE="$TEST_TYPE" -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
    if [ "$TEST_TYPE" = "UT" ]; then
        read -p "Enter MCU ID (numerical): " TARGET_ID
    else
        read -p "Enter board ID (numerical): " TARGET_ID
    fi
    if [ -z "$TARGET_ID" ] || [ "$TARGET_ID" = "0" ]; then
        run_tests
        return
    fi
    cmake -DFUNCTION_ID="TEST_COVERAGE" -DTEST_TYPE="$TEST_TYPE" -DTARGET_ID="$TARGET_ID" -P CMake/HelperTools/Build_Handler/Build_Handler.cmake
    pause
    menu
}

run_module_update() {
    clear
    cmake -DFUNCTION_ID="VERSION_LIST" -P CMake/Updater/Updater.cmake
    read -p "Enter first update ID (numerical, empty = first): " FROM_VERSION_ID
    read -p "Enter last update ID (numerical, empty or 0 = latest): " TO_VERSION_ID
    echo
    cmake -DFUNCTION_ID="MODULE_LIST" -P CMake/Updater/Updater.cmake
    read -p "Enter module IDs (separated by comma, empty or 0 = all): " MODULE_IDS
    echo
    echo "Branches of the module repositories (local and origin branches):"
    echo "  empty    - checked out branches only"
    echo "  branches - names or patterns separated by comma, e.g. Dev/STM32F4/*,Releases/STM32G4"
    read -p "Enter branches: " UPDATE_BRANCHES
    echo
    echo "1: Dry run - show changes only (default)"
    echo "2: Apply - keep changes uncommitted (checked out branches only)"
    echo "3: Apply and commit"
    read -p "Enter update mode (1-3): " MODE_ID
    UPDATE_MODE="DRY_RUN"
    COMMIT_MESSAGE=""
    UPDATE_PUSH="OFF"
    case "$MODE_ID" in
        2) UPDATE_MODE="APPLY" ;;
        3)
            UPDATE_MODE="COMMIT"
            read -p "Enter commit message (e.g. AB#123: Module CMakeLists updated.): " COMMIT_MESSAGE
            read -p "Push committed branches to origin (y/N): " PUSH_ANSWER
            if [ "$PUSH_ANSWER" = "y" ] || [ "$PUSH_ANSWER" = "Y" ]; then
                UPDATE_PUSH="ON"
            fi
            ;;
    esac
    cmake -DFUNCTION_ID="UPDATE" -DFROM_VERSION_ID="$FROM_VERSION_ID" -DTO_VERSION_ID="$TO_VERSION_ID" \
          -DMODULE_IDS="$MODULE_IDS" -DUPDATE_BRANCHES="$UPDATE_BRANCHES" -DUPDATE_MODE="$UPDATE_MODE" \
          -DUPDATE_COMMIT_MESSAGE="$COMMIT_MESSAGE" -DUPDATE_PUSH="$UPDATE_PUSH" -P CMake/Updater/Updater.cmake
    pause
    initialization
}

artifacts_menu() {
    clear
    echo "====================================="
    echo "0: Back to configuration menu"
    echo "1: Install artifacts of ArtifactsConfig.txt"
    echo "2: Install one artifact"
    echo "3: Show artifacts (configuration, cache folder, installed versions)"
    echo "====================================="
    read -p "Enter your selection (0-3): " choice
    case "$choice" in
        0) initialization ;;
        1) run_artifacts_install ;;
        2) run_artifacts_install_one ;;
        3) run_artifacts_show ;;
        *)
            echo "Incorrect selection. Try again."
            pause
            artifacts_menu
            ;;
    esac
}

run_artifacts_install() {
    clear
    read -p "Offline mode - check the local cache only, no download (y/N): " OFFLINE_ANSWER
    OFFLINE="OFF"
    if [ "$OFFLINE_ANSWER" = "y" ] || [ "$OFFLINE_ANSWER" = "Y" ]; then
        OFFLINE="ON"
    fi
    cmake -DFUNCTION_ID="INSTALL" -DOFFLINE="$OFFLINE" -P CMake/HelperTools/Artifacts_Handler/Artifacts_Menu.cmake
    pause
    artifacts_menu
}

run_artifacts_install_one() {
    clear
    read -p "Enter artifact name (e.g. ninja, empty = back): " ARTIFACT_NAME
    if [ -z "$ARTIFACT_NAME" ]; then
        artifacts_menu
        return
    fi
    read -p "Enter Bin version (X.Y.Z, empty = latest): " ARTIFACT_BIN_VERSION
    read -p "Enter Core version (X.Y.Z, empty = latest): " ARTIFACT_CORE_VERSION
    cmake -DFUNCTION_ID="INSTALL_ONE" -DARTIFACT_NAME="$ARTIFACT_NAME" -DARTIFACT_BIN_VERSION="$ARTIFACT_BIN_VERSION" \
          -DARTIFACT_CORE_VERSION="$ARTIFACT_CORE_VERSION" -P CMake/HelperTools/Artifacts_Handler/Artifacts_Menu.cmake
    pause
    artifacts_menu
}

run_artifacts_show() {
    clear
    cmake -DFUNCTION_ID="SHOW" -P CMake/HelperTools/Artifacts_Handler/Artifacts_Menu.cmake
    pause
    artifacts_menu
}

end() {
    echo "Exiting..."
    pause
    exit 0
}

menu
