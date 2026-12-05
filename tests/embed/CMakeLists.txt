cmake_minimum_required(VERSION 3.28)
project(embed_game LANGUAGES CXX)

# A game's own GDExtension with Baker for Godot's runtime linked into it, as a game with
# C++ of its own would build one (include/baker_godot/embed.hpp). tests/embed.sh builds it
# and runs the runtime's tests on it.
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

add_subdirectory(../.. baker-godot)

add_library(embed_game SHARED game.cpp)
target_link_libraries(embed_game PRIVATE baker_godot::runtime)
set_target_properties(embed_game PROPERTIES
  CXX_VISIBILITY_PRESET hidden
  VISIBILITY_INLINES_HIDDEN ON
  PREFIX "lib"
  LIBRARY_OUTPUT_DIRECTORY "$<1:${CMAKE_CURRENT_BINARY_DIR}/out>"
  RUNTIME_OUTPUT_DIRECTORY "$<1:${CMAKE_CURRENT_BINARY_DIR}/out>")
if(MSVC)
  target_compile_options(embed_game PRIVATE /W4 /permissive- /utf-8 /EHs-c-)
  target_compile_definitions(embed_game PRIVATE _HAS_EXCEPTIONS=0)
else()
  target_compile_options(embed_game PRIVATE -Wall -Wextra -Wpedantic -fno-exceptions)
endif()
