#!/usr/bin/env bash
# Build the original XMP (fastdnamp) and mms 1.5 sources with the fewest changes.
# Usage: baseline/build.sh <work-dir>
# Puts fastdnamp in <work-dir>/xmpbuild/ and mms in <work-dir>/mms/mms_source/distribution/.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mkdir -p "$1" && cd "$1" && pwd)

# useful_libs: Will White's sibling library, pinned to the commit used for the baseline.
if [ ! -d "$work/useful_libs" ]; then
  git clone -q https://github.com/wtwhite/useful_libs.git "$work/useful_libs"
fi
git -C "$work/useful_libs" checkout -q ce5e463
mkdir -p "$work/useful_libs/source/build"
(cd "$work/useful_libs/source/build" &&
  cmake -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_BUILD_TYPE=Release .. >/dev/null &&
  cmake --build . >/dev/null)

# XMP: the CMake policy override is the only change.
mkdir -p "$work/xmpbuild"
(cd "$work/xmpbuild" &&
  cmake -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_BUILD_TYPE=Release \
    -DUSEFUL_LIBS_INCLUDE_DIR="$work/useful_libs/include" \
    -DUSEFUL_LIBS_LIB_DIR="$work/useful_libs/lib" "$repo/src" >/dev/null &&
  cmake --build . -j4 >/dev/null)

# mms 1.5: the sources predate standard-header rules, so force-include the
# missing headers and allow the old const conversions. No source edits.
rm -rf "$work/mms"; mkdir -p "$work/mms"
unzip -q -o "$repo/mms_1.5/mms 1.5.zip" -d "$work/mms"
mv "$work/mms/mms 1.5/mms_source" "$work/mms/mms_source"
mkdir -p "$work/mms/mms_source/bin" "$work/mms/mms_source/distribution"
make -s -C "$work/mms/mms_source" -j4 \
  CXXFLAGS="-fexpensive-optimizations -O3 -include cstring -include algorithm -include cstdlib -fpermissive" \
  2>/dev/null
ls -l "$work/xmpbuild/fastdnamp" "$work/mms/mms_source/distribution/mms"
