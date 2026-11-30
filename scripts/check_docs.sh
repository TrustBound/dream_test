#!/bin/sh
# Fail when a page of the built docs shows @internal. HexDocs prints
# @internal where a public signature names a type from a hidden module, a
# type that users cannot import or read about. Run it after
# "gleam docs build".
set -eu

pages=$(grep -rl '@internal' build/dev/docs/dream_test --include='*.html' || true)
if [ -n "$pages" ]; then
  echo "These docs pages show a hidden type (@internal):"
  echo "$pages"
  exit 1
fi
