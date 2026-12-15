# Reads an obn.conf-style template and sets <out_var> to raw-string literal
# lines (R"obn(...)obn") that concatenate back to the file byte for byte.
#
# MSVC rejects a single raw-string literal with C2026 "string too big" well
# under the documented 65535-byte cap (the conf template crossed ~16.6 KB
# and stopped compiling), so it is split into adjacent literals like the CA
# bundle: the compiler concatenates them into one string constant at compile
# time with no limit on the total. Chunks end on a newline to keep UTF-8
# sequences intact. A ")obn" in the file would end the raw string early, so
# refuse to generate rather than emit broken code.
function(obn_conf_template_literals out_var conf_path)
    file(READ "${conf_path}" _obn_conf_full)
    string(FIND "${_obn_conf_full}" ")obn" _obn_conf_bad)
    if(NOT _obn_conf_bad LESS 0)
        message(FATAL_ERROR
                "${conf_path} contains \")obn\", which terminates the raw "
                "string in obn_conf_default.h; change the delimiter there")
    endif()
    string(LENGTH "${_obn_conf_full}" _obn_conf_total)
    set(_obn_conf_chunks "")
    set(_obn_conf_chunk_size 8000)
    set(_obn_conf_pos 0)
    while(_obn_conf_pos LESS _obn_conf_total)
        math(EXPR _obn_conf_remaining "${_obn_conf_total} - ${_obn_conf_pos}")
        if(_obn_conf_remaining GREATER _obn_conf_chunk_size)
            string(SUBSTRING "${_obn_conf_full}" ${_obn_conf_pos}
                   ${_obn_conf_chunk_size} _obn_conf_chunk)
            string(FIND "${_obn_conf_chunk}" "\n" _obn_conf_nl REVERSE)
            if(_obn_conf_nl LESS 0)
                message(FATAL_ERROR
                        "${conf_path}: no newline within "
                        "${_obn_conf_chunk_size} bytes at offset "
                        "${_obn_conf_pos}")
            endif()
            math(EXPR _obn_conf_take "${_obn_conf_nl} + 1")
            string(SUBSTRING "${_obn_conf_chunk}" 0 ${_obn_conf_take}
                   _obn_conf_chunk)
        else()
            set(_obn_conf_take ${_obn_conf_remaining})
            string(SUBSTRING "${_obn_conf_full}" ${_obn_conf_pos}
                   ${_obn_conf_take} _obn_conf_chunk)
        endif()
        string(APPEND _obn_conf_chunks
               "    R\"obn(${_obn_conf_chunk})obn\"\n")
        math(EXPR _obn_conf_pos "${_obn_conf_pos} + ${_obn_conf_take}")
    endwhile()
    set(${out_var} "${_obn_conf_chunks}" PARENT_SCOPE)
endfunction()
