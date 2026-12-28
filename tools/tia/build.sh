#!/usr/bin/env bash
# The coverage build test impact records on: Debug, gcc --coverage (C and C++), as CI's builder
# configures it otherwise.
set -eux
root=$(cd "$(dirname "$0")/../.." && pwd)
cov="--coverage -fprofile-update=atomic"
cmake -B "$root/build" -S "$root" -DCMAKE_BUILD_TYPE=Debug -GNinja -DENABLE_CCACHE=ON \
  -DCMAKE_C_COMPILER=gcc -DCMAKE_CXX_COMPILER=g++ \
  -DCMAKE_CXX_FLAGS="-no-pie $cov" -DCMAKE_C_FLAGS="$cov" -DDF_MINIMAL_DEBUG_INFO=ON \
  -DPRINT_STACKTRACES_ON_SIGNAL=ON -DWITH_GCP=OFF -DWITH_UNWIND=OFF -DWITH_GPERF=OFF \
  -DWITH_ASAN=OFF -DWITH_USAN=OFF -DLEGACY_GLOG=OFF
cd "$root/build"
ccache -z || true
ninja src/all
ccache -s || true
