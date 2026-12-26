# SQUELETTE DE REFERENCE : préférez le fichier généré par niosv-app.
cmake_minimum_required(VERSION 3.14)
include(${CMAKE_CURRENT_SOURCE_DIR}/../bsp/toolchain.cmake)
project(app C CXX ASM)

add_subdirectory(../bsp BspBuild)

add_executable(app.elf main.c)
target_link_libraries(app.elf PRIVATE
    -T "${BspLinkerScript}" -nostdlib "${ExtraArchiveLibraries}"
    -Wl,--start-group "${BspLibName}" -lc -lstdc++ -lgcc -lm -Wl,--end-group)
