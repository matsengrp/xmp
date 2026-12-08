cmake_minimum_required(VERSION 3.20)
project(xmp LANGUAGES C)

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

set(CMAKE_C_STANDARD 17)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

# ---------------------------------------------------------------------------
# Compile-time switches, written into switches.h. The defaults reproduce the
# configuration of the published program (see tests/README.md).
# ---------------------------------------------------------------------------
set(XMP_FITCH "FASTC64" CACHE STRING "Fitch implementation: FASTC64, FASTC or BASIC")
set_property(CACHE XMP_FITCH PROPERTY STRINGS FASTC64 FASTC BASIC)
option(DEBUG "Print debugging output (fastdnamp prints it on stdout and stderr)" ON)
option(MEASURE "Count operations and print statistics at the end of a run" ON)
option(STOPEARLY "Stop a Fitch computation as soon as the score exceeds the bound" ON)
option(FASTWEIGHT1FITCH "Optimize Fitch computations for weight-1 columns" ON)
option(WEIGHT1MULTIPLY "Sum weight-1 column scores with one multiply" ON)
option(TARGETMULTI "Build the MPI parallel version (untested since 2010)" OFF)
option(SYNCHRONOUSSENDS "MPI version: use synchronous sends (MPI_Issend)" OFF)
set(SITESPERBYTE 2 CACHE STRING "Sites packed into one byte (1 or 2)")

set(BASICFITCH OFF)
set(FASTCFITCH OFF)
set(FASTC64FITCH OFF)
if(XMP_FITCH STREQUAL "FASTC64")
  set(FASTC64FITCH ON)
  set(_default_block 8)
elseif(XMP_FITCH STREQUAL "FASTC")
  set(FASTCFITCH ON)
  set(_default_block 4)
elseif(XMP_FITCH STREQUAL "BASIC")
  set(BASICFITCH ON)
  set(_default_block 4)
else()
  message(FATAL_ERROR "XMP_FITCH must be FASTC64, FASTC or BASIC, not '${XMP_FITCH}'")
endif()
set(BYTESPERBLOCK ${_default_block} CACHE STRING "Bytes per block of packed sites")

set(INLINE_KEYWORD inline)
set(FASTCALL_KEYWORD "")
set(HAS_POSIX_TIMER ON)
set(HAS_GETTIMEOFDAY ON)
configure_file(xmp/switches.h.in ${CMAKE_CURRENT_BINARY_DIR}/switches.h)

# ---------------------------------------------------------------------------
# fastdnamp
# ---------------------------------------------------------------------------
add_executable(fastdnamp
  xmp/fastdnamp.c
  xmp/common.c
  xmp/bound.c
  xmp/distbasesbound.c
  xmp/incompatbound.c
  xmp/mstbound.c
  xmp/hittingsetbound.c
  xmp/yanbader.c
  xmp/seq_b1.c
  xmp/seq_b2_w1_basic.c
  xmp/seq_b2_w4_fastc.c
  xmp/sitepaircosts.c
  xmp/ordertaxa.c
  xmp/partbound.c
  xmp/maketempfile.c
  xmp/greedytree.c
  xmp/tbr.c
  xmp/timer_posix.c
  xmp/elapsedtime_posix.c
  third_party/useful_libs/procargs.c
)
if(FASTC64FITCH)
  target_sources(fastdnamp PRIVATE xmp/seq_b2_w8_fastc64.c)
endif()
if(MEASURE)
  target_sources(fastdnamp PRIVATE xmp/measure.c)
endif()

target_include_directories(fastdnamp PRIVATE
  ${CMAKE_CURRENT_BINARY_DIR} xmp third_party/useful_libs)

if(CMAKE_C_BYTE_ORDER STREQUAL "BIG_ENDIAN")
  target_compile_definitions(fastdnamp PRIVATE BIGENDIAN)
else()
  target_compile_definitions(fastdnamp PRIVATE LITTLEENDIAN)
endif()
# POSIX and BSD functions: posix_memalign, gethostname, sigaction, gettimeofday.
target_compile_definitions(fastdnamp PRIVATE _DEFAULT_SOURCE)

if(CMAKE_C_COMPILER_ID MATCHES "GNU|Clang")
  target_compile_options(fastdnamp PRIVATE -Wall -Wextra)
endif()

if(TARGETMULTI)
  find_package(MPI REQUIRED COMPONENTS C)
  target_sources(fastdnamp PRIVATE xmp/mpiboss.c xmp/mpiworker.c)
  target_link_libraries(fastdnamp PRIVATE MPI::MPI_C)
endif()

# ---------------------------------------------------------------------------
# Tests: the golden outputs in tests/golden.
# ---------------------------------------------------------------------------
enable_testing()
add_test(NAME golden_xmp
  COMMAND ${CMAKE_CURRENT_SOURCE_DIR}/tests/run_golden.sh xmp $<TARGET_FILE:fastdnamp>)
