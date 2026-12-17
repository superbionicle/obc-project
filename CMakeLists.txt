cmake_minimum_required(VERSION 3.28)
project(obc VERSION 0.1.1 LANGUAGES C CXX ASM)
set(CMAKE_CXX_STANDARD 23)

option(OBC_BUILD_TESTS ON)
option(OBC_WARNINGS_AS_ERRORS OFF)

include(cmake/CompilerWarnings.cmake)

add_subdirectory(libs/protocol)
add_subdirectory(ground)