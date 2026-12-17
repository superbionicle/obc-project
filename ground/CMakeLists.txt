add_executable(obc-ground main.cpp)
target_link_libraries(obc-ground PRIVATE obc::protocol)
obcSetWarnings(obc-ground)