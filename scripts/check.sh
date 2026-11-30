#!/bin/sh
# What CI runs: the format check, the build, the tests with line coverage,
# the docs build and its check for hidden types, and the snippets tests,
# which also check every code block of the docs. "make check" runs this.
set -eu

gleam format --check src test
gleam build
gleam test
gleam docs build
sh scripts/check_docs.sh
cd examples/snippets
gleam format --check
gleam test
