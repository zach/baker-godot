cmake_minimum_required(VERSION 3.28)
project(baker_godot LANGUAGES CXX)

# Baker for Godot: a GDExtension over Baker's public headers.
#
#   cmake -B build -DGODOTCPP_TARGET=template_debug     # the game, run from the editor
#   cmake -B build-editor -DGODOTCPP_TARGET=editor      # the editor plugin (step 2)
#   cmake -B build-release -DGODOTCPP_TARGET=template_release   # exports: BAKER_SHIPPING
#
# The library lands in sample/addons/baker/bin/, where baker.gdextension names it.
#
# A game with its own GDExtension adds this directory (add_subdirectory or FetchContent) and
# links baker_godot::runtime into it, so the game's C++ and the addon share one Baker
# (include/baker_godot/embed.hpp). godot-cpp and Baker are the game's if it declared them
# first, and this extension's own library is then not built.

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
# Everything links into one shared library.
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

include(FetchContent)

# godot-cpp, for one Godot version line (4.7): its 10.0.0 targets 4.3 to 4.7 by an API
# version. Its headers are not ours to warn about.
set(GODOTCPP_SYSTEM_HEADERS ON CACHE BOOL "" FORCE)
set(GODOTCPP_API_VERSION "4.7" CACHE STRING "" FORCE)
if(NOT TARGET godot-cpp)
  FetchContent_Declare(godot-cpp
    GIT_REPOSITORY https://github.com/godotengine/godot-cpp.git
    GIT_TAG        10.0.0-stable)
  FetchContent_MakeAvailable(godot-cpp)
endif()

# Baker, through its public headers only, at a released version.
# A local checkout: -DFETCHCONTENT_SOURCE_DIR_BAKER=/path/to/baker
if(GODOTCPP_TARGET STREQUAL "template_release")
  set(BAKER_SHIPPING ON CACHE BOOL "Exports are shipping builds" FORCE)
endif()
set(BAKER_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(BAKER_BUILD_TOOLS OFF CACHE BOOL "" FORCE)
set(BAKER_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
if(NOT TARGET baker::baker)
  FetchContent_Declare(baker
    GIT_REPOSITORY https://github.com/zach/baker.git
    GIT_TAG        v0.10.0)
  FetchContent_MakeAvailable(baker)
endif()

# The runtime: everything but an entry point. This repository's extension is it plus one;
# a game's extension links it and calls baker_godot::register_types from its own.
add_library(baker_godot_runtime STATIC
  src/embed.cpp
  src/godot_files.cpp
  src/values.cpp
  src/baker_runtime.cpp
  src/baker_binding.cpp)
add_library(baker_godot::runtime ALIAS baker_godot_runtime)
target_include_directories(baker_godot_runtime PUBLIC include)
target_link_libraries(baker_godot_runtime
  PUBLIC godot-cpp baker::baker
  PRIVATE baker::host baker::tools)
set_target_properties(baker_godot_runtime PROPERTIES
  CXX_VISIBILITY_PRESET hidden
  VISIBILITY_INLINES_HIDDEN ON)

option(BAKER_GODOT_WERROR "Warnings are errors" OFF)
function(baker_godot_warnings target)
  if(MSVC)
    target_compile_options(${target} PRIVATE /W4 /permissive- /utf-8 /EHs-c-)
    # fopen is fine: every result is checked.
    target_compile_definitions(${target} PRIVATE _HAS_EXCEPTIONS=0 _CRT_SECURE_NO_WARNINGS)
  else()
    target_compile_options(${target} PRIVATE -Wall -Wextra -Wpedantic -Wshadow -fno-exceptions)
  endif()
  if(BAKER_GODOT_WERROR)
    set_target_properties(${target} PROPERTIES COMPILE_WARNING_AS_ERROR ON)
  endif()
endfunction()
baker_godot_warnings(baker_godot_runtime)

if(NOT PROJECT_IS_TOP_LEVEL)
  return()
endif()

add_library(baker_godot SHARED src/register_types.cpp)
target_link_libraries(baker_godot PRIVATE baker_godot_runtime)
baker_godot_warnings(baker_godot)

get_target_property(GODOTCPP_SUFFIX godot-cpp GODOTCPP_SUFFIX)
set(BAKER_GODOT_BIN "${CMAKE_CURRENT_SOURCE_DIR}/sample/addons/baker/bin")
set_target_properties(baker_godot PROPERTIES
  CXX_VISIBILITY_PRESET hidden
  VISIBILITY_INLINES_HIDDEN ON
  LIBRARY_OUTPUT_DIRECTORY "$<1:${BAKER_GODOT_BIN}>"
  RUNTIME_OUTPUT_DIRECTORY "$<1:${BAKER_GODOT_BIN}>"
  PDB_OUTPUT_DIRECTORY     "$<1:${BAKER_GODOT_BIN}>"
  PREFIX "lib"
  OUTPUT_NAME "baker_godot${GODOTCPP_SUFFIX}")
