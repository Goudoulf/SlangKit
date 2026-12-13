# Copyright 2026 Sankhesh Jhaveri
# SPDX-License-Identifier: BSD-3-Clause

set(SLANGKIT_FUZZ_SECONDS 30 CACHE STRING "How long each fuzzer runs as a test; 0 only replays the corpus")

function(slangkit_fuzzer name)
  add_executable(${name} ${name}.cpp)
  target_link_libraries(${name} PRIVATE SlangKit::SlangKit)
  target_link_options(${name} PRIVATE -fsanitize=fuzzer)
  # New inputs go to the first directory. The second holds inputs that once found a bug.
  file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/${name}-corpus")
  set(_corpus "${CMAKE_CURRENT_BINARY_DIR}/${name}-corpus")
  if(IS_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/corpus/${name}")
    list(APPEND _corpus "${CMAKE_CURRENT_SOURCE_DIR}/corpus/${name}")
  endif()
  if(SLANGKIT_FUZZ_SECONDS GREATER 0)
    set(_run -max_total_time=${SLANGKIT_FUZZ_SECONDS})
  else()
    set(_run -runs=0)
  endif()
  add_test(NAME SlangKit.Fuzz.${name}
    COMMAND ${name} ${_run} -max_len=4096 ${_corpus})
endfunction()

slangkit_fuzzer(FuzzReproducer)
if(SLANGKIT_SLANG_ENABLED)
  slangkit_fuzzer(FuzzCache)
endif()
