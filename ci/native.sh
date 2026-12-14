#!/usr/bin/env bash
set -euo pipefail
out=$(mktemp -d)
for source in arena/native/*_test.c; do
  cc -std=c11 -Wall -Wextra -Werror "$source" -o "$out/test" -lm
  "$out/test"
done
