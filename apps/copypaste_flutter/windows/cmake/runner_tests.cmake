# Native runner unit tests, built only with -DCOPYPASTE_RUNNER_TESTS=ON.
# The test binary compiles every runner source except the entry point with the
# runner's own definitions, options and libraries, so it tests the shipped code.
include(FetchContent)
FetchContent_Declare(googletest
  URL https://github.com/google/googletest/releases/download/v1.18.0/googletest-1.18.0.tar.gz
  URL_HASH SHA256=6e3191c1455468b3fc35a417fb565c1c5071aee1b7e7f85e30cf48a98d37d8b5
)
set(gtest_force_shared_crt ON CACHE BOOL "" FORCE)
set(INSTALL_GTEST OFF CACHE BOOL "" FORCE)
set(BUILD_GMOCK OFF CACHE BOOL "" FORCE)
FetchContent_MakeAvailable(googletest)

get_target_property(_runner_sources ${BINARY_NAME} SOURCES)
set(_runner_test_sources)
foreach(_source IN LISTS _runner_sources)
  if(_source MATCHES "(^|/)main\\.cpp$|\\.rc$|\\.manifest$")
    continue()
  endif()
  if(NOT IS_ABSOLUTE "${_source}")
    set(_source "${CMAKE_CURRENT_SOURCE_DIR}/runner/${_source}")
  endif()
  list(APPEND _runner_test_sources "${_source}")
endforeach()

add_executable(runner_tests EXCLUDE_FROM_ALL
  "${CMAKE_CURRENT_SOURCE_DIR}/runner/test/quick_paste_presentation_test.cpp"
  ${_runner_test_sources}
)
foreach(_property COMPILE_DEFINITIONS COMPILE_OPTIONS COMPILE_FEATURES
                  INCLUDE_DIRECTORIES LINK_LIBRARIES)
  get_target_property(_runner_${_property} ${BINARY_NAME} ${_property})
  if(NOT _runner_${_property})
    message(FATAL_ERROR "The runner target has no ${_property} to share with its tests")
  endif()
endforeach()
target_compile_definitions(runner_tests PRIVATE ${_runner_COMPILE_DEFINITIONS})
target_compile_options(runner_tests PRIVATE ${_runner_COMPILE_OPTIONS})
target_compile_features(runner_tests PRIVATE ${_runner_COMPILE_FEATURES})
target_include_directories(runner_tests PRIVATE ${_runner_INCLUDE_DIRECTORIES})
target_link_libraries(runner_tests PRIVATE ${_runner_LINK_LIBRARIES} GTest::gtest_main)

# The engine and plugin DLLs the runner loads from its bundle directory.
add_custom_command(TARGET runner_tests POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    "${FLUTTER_LIBRARY}" ${PLUGIN_BUNDLED_LIBRARIES} "$<TARGET_FILE_DIR:runner_tests>"
  VERBATIM
)

enable_testing()
add_test(NAME runner_tests COMMAND runner_tests)
