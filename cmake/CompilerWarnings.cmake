function(obcSetWarnings iTargetName)
    set(warningList
        -Wall
        -Wextra
        -Wpedantic
        -Wshadow
        -Wconversion
        -Wsign-conversion
        -Wold-style-cast
        -Wnon-virtual-dtor
        -Wcast-align
        -Wnull-dereference
    )

    if(WARNINGS_AS_ERRORS)
        set(warningList ${warningList} -Werror)
    endif()

    target_compile_options(${iTargetName} PRIVATE ${warningList})
endfunction()