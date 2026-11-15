#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p .build-cache/tests
clang -std=c11 -O2 -fsanitize=address,undefined \
  -I Sources/AudioRing/include \
  Sources/AudioRing/AudioRing.c test_audio.c \
  -o .build-cache/tests/test-audio
.build-cache/tests/test-audio
