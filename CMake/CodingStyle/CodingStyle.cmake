################################################################################
# Author: Mr.Nobody
# file:  CodingStyle.cmake
# brief: Check of the coding rules by clang-tidy in the Debug and Release build.
#
# clang-tidy (artifact "clang", CLANG_TIDY_EXECUTABLE exported by the artifact
# initialization) checks every C and C++ source right after its compilation
# with the rules of ClangTidy.yaml: the findings are warnings in the Debug build
# and errors in the Release build. clang parses the sources for the MCU: target
# arm-none-eabi, C library headers (newlib) and C++ library headers (libstdc++)
# of the compiler.
#
# Third-party code switches the check off in its own CMakeLists.txt (added by
# add_subdirectory), before its targets are created:
#
#   set(CMAKE_C_CLANG_TIDY "")
#
# The C++ sources of such targets are not checked either and their include
# directories are system include directories of the other targets, so their
# headers are not checked. Included by Build.cmake, a project does not use it
# directly.
################################################################################

include_guard(GLOBAL)

#=============================== Constant values ==============================#

set(CODING_STYLE_RULES_FILE             "${CMAKE_CURRENT_LIST_DIR}/ClangTidy.yaml")

#================================ Functions ===================================#

#------------------------------------------------------------------------------#
# Returns the build targets of a folder and of all its subfolders.
#
# TARGETS_VAR [out]: List of the targets
# DIRECTORY   [in]:  Source folder (project root or folder of add_subdirectory)
#------------------------------------------------------------------------------#
function(CodingStyle_Get_Targets TARGETS_VAR DIRECTORY)

    get_property(FOLDER_TARGETS DIRECTORY "${DIRECTORY}" PROPERTY BUILDSYSTEM_TARGETS)
    get_property(SUBDIRECTORIES DIRECTORY "${DIRECTORY}" PROPERTY SUBDIRECTORIES)

    foreach(SUBDIRECTORY IN LISTS SUBDIRECTORIES)
        CodingStyle_Get_Targets(SUBDIRECTORY_TARGETS "${SUBDIRECTORY}")
        list(APPEND FOLDER_TARGETS ${SUBDIRECTORY_TARGETS})
    endforeach()

    set(${TARGETS_VAR} "${FOLDER_TARGETS}" PARENT_SCOPE)

endfunction(CodingStyle_Get_Targets)


#------------------------------------------------------------------------------#
# Returns the include directories of the C++ library (libstdc++) of the C++
# compiler for the flags of the project, as the compiler lists them (-E -v).
# clang does not find the folder of the multilib variant (bits/c++config.h of
# thumb/v6-m/nofp, ...) of arm-none-eabi-g++ itself.
#
# DIRECTORIES_VAR [out]: List of the directories
#------------------------------------------------------------------------------#
function(CodingStyle_Get_CxxLibraryDirs DIRECTORIES_VAR)

    set(EMPTY_SOURCE "${CMAKE_BINARY_DIR}/CodingStyle/Empty.cpp")
    file(WRITE "${EMPTY_SOURCE}" "")

    separate_arguments(COMPILER_FLAGS NATIVE_COMMAND "${CMAKE_CXX_FLAGS}")

    execute_process(COMMAND "${CMAKE_CXX_COMPILER}" ${COMPILER_FLAGS} -E -v "${EMPTY_SOURCE}"
                    OUTPUT_QUIET
                    ERROR_VARIABLE COMPILER_OUTPUT)

    string(REGEX MATCH "search starts here:\n(.*)End of search list" SEARCH_LIST "${COMPILER_OUTPUT}")
    string(REPLACE "\n" ";" SEARCH_LINES "${CMAKE_MATCH_1}")

    set(CXX_LIBRARY_DIRS "")

    foreach(SEARCH_LINE IN LISTS SEARCH_LINES)
        string(STRIP "${SEARCH_LINE}" SEARCH_DIR)
        if(SEARCH_DIR MATCHES "/c\\+\\+/")
            list(APPEND CXX_LIBRARY_DIRS "${SEARCH_DIR}")
        else()
            # Headers of the C library or of the compiler - clang uses --sysroot and its built-in headers
        endif()
    endforeach()

    set(${DIRECTORIES_VAR} "${CXX_LIBRARY_DIRS}" PARENT_SCOPE)

endfunction(CodingStyle_Get_CxxLibraryDirs)


#------------------------------------------------------------------------------#
# Completes the check when all targets exist and the flags of the project are
# final (end of the configuration of the project folder):
#  - own targets: C++ sources are checked with the C++ library headers of the
#    compiler (CodingStyle_Get_CxxLibraryDirs)
#  - third-party targets (C check switched off): C++ check switched off, their
#    include directories become system include directories of the other targets
#    - clang-tidy shows no diagnostics of system headers
#------------------------------------------------------------------------------#
function(CodingStyle_Finish_Targets)

    CodingStyle_Get_CxxLibraryDirs(CXX_LIBRARY_DIRS)

    set(CXX_LIBRARY_ARGS "")

    foreach(CXX_LIBRARY_DIR IN LISTS CXX_LIBRARY_DIRS)
        list(APPEND CXX_LIBRARY_ARGS "--extra-arg=-isystem${CXX_LIBRARY_DIR}")
    endforeach()

    CodingStyle_Get_Targets(PROJECT_TARGETS "${CMAKE_SOURCE_DIR}")

    foreach(TARGET_NAME IN LISTS PROJECT_TARGETS)

        get_target_property(TARGET_TYPE           "${TARGET_NAME}" TYPE)
        get_target_property(TARGET_C_CLANG_TIDY   "${TARGET_NAME}" C_CLANG_TIDY)
        get_target_property(TARGET_CXX_CLANG_TIDY "${TARGET_NAME}" CXX_CLANG_TIDY)

        if(NOT TARGET_TYPE MATCHES "^(STATIC_LIBRARY|OBJECT_LIBRARY|EXECUTABLE)$")
            # No compiled sources (interface library, custom target) - no action required
        elseif(NOT TARGET_C_CLANG_TIDY)
            set_property(TARGET "${TARGET_NAME}" PROPERTY CXX_CLANG_TIDY "")
            get_property(INCLUDE_DIRECTORIES TARGET "${TARGET_NAME}" PROPERTY INTERFACE_INCLUDE_DIRECTORIES)
            set_property(TARGET "${TARGET_NAME}" APPEND PROPERTY INTERFACE_SYSTEM_INCLUDE_DIRECTORIES ${INCLUDE_DIRECTORIES})
        elseif(TARGET_CXX_CLANG_TIDY)
            set_property(TARGET "${TARGET_NAME}" APPEND PROPERTY CXX_CLANG_TIDY ${CXX_LIBRARY_ARGS})
        else()
            # C++ check switched off for the own target - no action required
        endif()

    endforeach()

endfunction(CodingStyle_Finish_Targets)


#------------------------------------------------------------------------------#
# Switches clang-tidy on for the C and C++ targets created after the call
# (variables CMAKE_C_CLANG_TIDY / CMAKE_CXX_CLANG_TIDY of the calling folder):
# warnings in the Debug build, errors in the Release build. Without the
# artifact clang the code is not checked (warning).
#------------------------------------------------------------------------------#
function(CodingStyle_Enable)

    if(NOT CLANG_TIDY_EXECUTABLE)
        message(WARNING "Artifact clang is not loaded (ArtifactsConfig.txt) - the coding style is not checked.")
    else()

        # Headers of the C library of the compiler (<compiler>/../arm-none-eabi/include)
        execute_process(COMMAND "${CMAKE_C_COMPILER}" -print-sysroot
                        OUTPUT_VARIABLE COMPILER_SYSROOT
                        OUTPUT_STRIP_TRAILING_WHITESPACE)

        set(CLANG_TIDY_COMMAND "${CLANG_TIDY_EXECUTABLE}"
                               "--config-file=${CODING_STYLE_RULES_FILE}"
                               "--experimental-custom-checks"
                               "--quiet"
                               "--extra-arg-before=--target=arm-none-eabi"
                               "--extra-arg=--sysroot=${COMPILER_SYSROOT}"
                               "--extra-arg=-Qunused-arguments"
                               "--extra-arg=-Wno-unknown-warning-option")

        if(CMAKE_BUILD_TYPE STREQUAL "Release")
            list(APPEND CLANG_TIDY_COMMAND "--warnings-as-errors=*")
            set(FINDINGS_LEVEL "errors")
        else()
            set(FINDINGS_LEVEL "warnings")
        endif()

        set(CMAKE_C_CLANG_TIDY   "${CLANG_TIDY_COMMAND}" PARENT_SCOPE)
        set(CMAKE_CXX_CLANG_TIDY "${CLANG_TIDY_COMMAND}" PARENT_SCOPE)

        cmake_language(DEFER DIRECTORY "${CMAKE_SOURCE_DIR}" CALL CodingStyle_Finish_Targets)

        message(STATUS "Coding style:         clang-tidy, findings are ${FINDINGS_LEVEL} (${CODING_STYLE_RULES_FILE})")

    endif()

endfunction(CodingStyle_Enable)
