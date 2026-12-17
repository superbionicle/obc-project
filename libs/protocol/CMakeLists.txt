add_library(obcProtocol src/version.cpp)
add_library(obc::protocol ALIAS obcProtocol)
configure_file(src/version.hpp.in ${CMAKE_CURRENT_BINARY_DIR}/generated/obc_version.hpp)
target_include_directories(obcProtocol PRIVATE ${CMAKE_CURRENT_BINARY_DIR}/generated)
target_include_directories(obcProtocol PUBLIC
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
    $<INSTALL_INTERFACE:include>
)
obcSetWarnings(obcProtocol)