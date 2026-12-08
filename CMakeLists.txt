cmake_minimum_required(VERSION 3.20)
project(xmp LANGUAGES C CXX)

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

set(CMAKE_C_STANDARD 17)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# ---------------------------------------------------------------------------
# Compile-time switches, written into switches.h. The defaults are those of the
# baseline build in tests/README.md, except DEBUG, which is now off. Both
# settings of DEBUG give the same trees and scores.
# ---------------------------------------------------------------------------
option(DEBUG "Print debugging output on stdout and stderr" OFF)
option(MEASURE "Count operations and print statistics at the end of a run" ON)
option(STOPEARLY "Stop a Fitch computation as soon as the score exceeds the bound" ON)
option(FASTWEIGHT1FITCH "Optimize Fitch computations for weight-1 columns" ON)
option(WEIGHT1MULTIPLY "Sum weight-1 column scores with one multiply" ON)
option(TARGETMULTI "Build the MPI parallel version (untested since 2010)" OFF)
option(SYNCHRONOUSSENDS "MPI version: use synchronous sends (MPI_Issend)" OFF)

# The Fitch implementation is the 64-bit C one. The original code also has
# FASTCFITCH and BASICFITCH variants. Both segfault on data/its/its10.phy, in
# the original build as well, so they cannot be selected.
set(BASICFITCH OFF)
set(FASTCFITCH OFF)
set(FASTC64FITCH ON)
set(SITESPERBYTE 2)
set(BYTESPERBLOCK 8)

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
  xmp/seq_b2_w8_fastc64.c
  xmp/timer_posix.c
  xmp/elapsedtime_posix.c
  third_party/useful_libs/procargs.c
)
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
  # GCC 14 and later make these errors by default; make them errors everywhere.
  target_compile_options(fastdnamp PRIVATE -Wall -Wextra
    -Werror=incompatible-pointer-types -Werror=implicit-function-declaration
    -Werror=int-conversion)
endif()

if(TARGETMULTI)
  find_package(MPI REQUIRED COMPONENTS C)
  target_sources(fastdnamp PRIVATE xmp/mpiboss.c xmp/mpiworker.c)
  target_link_libraries(fastdnamp PRIVATE MPI::MPI_C)
endif()

# ---------------------------------------------------------------------------
# mms: the MinMax Squeeze, version 1.5. The file list is that of its 2006 Makefile.
# ---------------------------------------------------------------------------
add_executable(mms
  mms/argList.cpp
  mms/benefit.cpp
  mms/fullPhylipAlignment.cpp
  mms/minmaxSqueeze.cpp
  mms/moveList.cpp
  mms/neighbourList.cpp
  mms/partition.cpp
  mms/phylipAlignment.cpp
  mms/subPhylipAlignment.cpp
  mms/treeSiteList.cpp
  mms/phylipTreeNode.cpp
  mms/phylipTree.cpp
  mms/distanceMatrix.cpp
  mms/likelyGroupPartition.cpp
  mms/treePartition.cpp
  mms/pairSplitPartition.cpp
  mms/filePartition.cpp
  mms/partitionFactory.cpp
  mms/partitionOptimiser.cpp
  mms/outputLog.cpp
  mms/utils.cpp
)
if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
  target_compile_options(mms PRIVATE -Wall -Wextra)
endif()

# ---------------------------------------------------------------------------
# Tests: the golden outputs in tests/golden.
# ---------------------------------------------------------------------------
enable_testing()
add_test(NAME golden_xmp
  COMMAND ${CMAKE_CURRENT_SOURCE_DIR}/tests/run_golden.sh xmp $<TARGET_FILE:fastdnamp>)
add_test(NAME golden_mms
  COMMAND ${CMAKE_CURRENT_SOURCE_DIR}/tests/run_golden.sh mms $<TARGET_FILE:mms>)
