<div align="center">
  <img src="https://raw.githubusercontent.com/TrustBound/dream/main/ricky_and_lucy.png" alt="Dream Logo" width="180">
  <h1>Dream Test</h1>
  <p><strong>Testing for Gleam, with coverage and recorded tests built in.</strong></p>

  <a href="https://hex.pm/packages/dream_test"><img src="https://img.shields.io/hexpm/v/dream_test?color=8e4bff&label=hex" alt="Hex.pm"></a>
  <a href="https://hexdocs.pm/dream_test/"><img src="https://img.shields.io/badge/docs-hexdocs-8e4bff" alt="Documentation"></a>
  <a href="https://github.com/TrustBound/dream_test/actions/workflows/ci.yml?query=branch%3Amain"><img src="https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/TrustBound/dream_test/badges/coverage.json" alt="Coverage"></a>
  <a href="https://github.com/TrustBound/dream_test/blob/main/LICENSE.md"><img src="https://img.shields.io/badge/license-MIT-blue" alt="License"></a>
</div>

<br>

## What is Dream Test?

Dream Test is testing for Gleam with everything you need built in. Write tests in the style that fits, from quick checks to plain-language feature specs. See exactly which lines your tests never reach, without adding another tool. Record real API calls and database queries once, and every run after that is fast, offline and the same.

## Features

### Built-in coverage

Dream Test measures which lines of your code your tests run. One line in your test `main` turns it on. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/coverage.md).

| Feature | What you get |
|---|---|
| 📈 **Line coverage** | After the test results, a table shows the percent of lines that ran in each file, and the lines that did not run |
| 🎯 **Minimums** | The run fails when the total coverage, or the coverage of one file, is below the percent that you set |
| 🙈 **Exclusions with reasons** | Exclude a file, a line, a block or a function, and the report shows the reason that you give |
| 📤 **Every format** | Write the report as LCOV, JSON, Cobertura XML, Markdown, or HTML that shows your source code |
| 🔀 **Merged runs** | Coverage from a server that your tests start, or from another BEAM, goes into the same report |
| 🧭 **Exact lines** | On Gleam 1.19 or later, each line in the report is a line of your Gleam source file |

### Recorded tests

Record HTTP calls and database queries one time, then play them back in each test run. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/recorded-http.md).

| Feature | What you get |
|---|---|
| 🎙️ **Recorded HTTP calls** | Tests of an API client run with no network, from the recordings that Dream HTTP Client writes |
| 🐘 **Recorded queries** | Tests of database code run with no PostgreSQL server, from the recordings that Dream Postgres writes. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/recorded-queries.md) |
| 🔁 **One command to refresh** | `RECORDER_MODE=record gleam test` makes new recordings, and `gleam test` plays them back |
| 🚫 **Clear misses** | A request or a query with no recording fails, and the report shows the closest recording and the parts that are different |

### Write tests

Unit tests, Gherkin features and snapshot tests, with setup that tests share. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/writing-tests.md).

| Feature | What you get |
|---|---|
| 🧪 **Unit tests** | `describe` and `group` put tests into named groups, and `it` defines one test |
| 🥒 **Gherkin specs** | Write scenarios in `.feature` files, or in Gleam code. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/gherkin-bdd.md) |
| 📸 **Snapshot testing** | The first run saves the output to a file, and each later run compares the output with that file. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/snapshot-testing.md) |
| 🔄 **Lifecycle hooks** | `before_all`, `after_all`, `before_each` and `after_each` run code before and after tests. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/lifecycle-hooks.md) |
| 🔗 **Shared context** | Start a resource one time, and give a typed value to each test. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/context-aware-tests.md) |
| 🏷️ **Tags** | Tag a test or a group, and run only the tests that have a given tag |
| 🖥️ **Command-line programs** | `vm.run` runs a function in a new BEAM and gives its exit code, stdout and stderr. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/testing-commands.md) |

### Check values

Assertions are pipes: the value goes through one matcher after another. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/assertions-and-matchers.md).

| Feature | What you get |
|---|---|
| ⛓️ **Pipe-first assertions** | Matchers chain in a pipe, and `or_fail_with` ends the chain with your failure message |
| 📦 **Built-in matchers** | Matchers for equality, booleans, options, results, lists, strings and comparisons |
| 🎁 **Unwrapping matchers** | `be_some`, `be_ok` and `be_error` give the value inside to the next matcher |
| 🛠️ **Custom matchers** | Write a matcher for your own types, and it chains like a built-in matcher. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/custom-matchers.md) |

### Run and report

The runner runs tests in parallel and keeps each test apart. You select the output. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/runner-and-execution.md).

| Feature | What you get |
|---|---|
| ⚡ **Parallel execution** | Tests run in parallel, and you set the maximum number that run at the same time |
| 🛡️ **Isolation** | Each test runs in its own process, so a crash or a timeout fails only that test |
| ⏱️ **Timeouts** | Set a default timeout for each test and hook, and a timeout for each group of suites |
| 🎯 **Run one test** | Each failed test shows `gleam test -- --only "<path>"`, the command that runs only that test |
| 🚨 **Exit status for CI** | When a test fails, the run exits with status 1 after all tests run and all output is complete |
| 📊 **Reporters** | Use the BDD, progress or JSON reporter, or write your own reporter. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/reporters.md) |

## A Quick Example

### A first test module <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/examples/snippets/test/snippets/guides/getting_started_first_test.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a> <a href="https://github.com/TrustBound/dream_test/blob/3.0.0/docs/guides/getting-started.md#a-first-test-module-"><img align="right" alt="Guide: Write and run your first test" title="Guide: Write and run your first test" src="https://img.shields.io/badge/%F0%9F%93%96_read-guide-blue.svg?style=flat-square"></a>

```gleam
import dream_test/matchers.{be_equal, be_ok, or_fail_with, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  exit_on_failure, progress_reporter, results_reporters, run,
}
import dream_test/unit.{describe, it}
import snippets.{add, divide}

pub fn tests() {
  describe("Calculator", [
    it("adds two numbers", fn() {
      add(2, 3)
      |> should
      |> be_equal(5)
      |> or_fail_with("2 + 3 should be 5")
    }),
    it("divides two numbers", fn() {
      divide(10, 2)
      |> should
      |> be_ok()
      |> be_equal(5)
      |> or_fail_with("10 / 2 should be 5")
    }),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> progress_reporter(progress.new())
  |> results_reporters([bdd.new()])
  |> exit_on_failure()
  |> run()
}
```

**Run this:** `gleam test` → the Calculator suite runs in the BDD report with both tests passing, and the exit status is 0.

## Installation

```sh
gleam add --dev dream_test
```

## Guides

- [Write and run your first test](https://github.com/TrustBound/dream_test/blob/main/docs/guides/getting-started.md): from an empty test folder to a green run, a red run you can read, and a CI job that fails when a test fails.
- [Organize tests with groups, skips and tags](https://github.com/TrustBound/dream_test/blob/main/docs/guides/writing-tests.md): groups, pending and skipped tests, tags, and filters that run part of a suite.
- [Check values with matchers](https://github.com/TrustBound/dream_test/blob/main/docs/guides/assertions-and-matchers.md): the assertion pipeline, which matcher fits which value, and what each failure prints.
- [Write your own matcher](https://github.com/TrustBound/dream_test/blob/main/docs/guides/custom-matchers.md): a matcher for your own types, its failure output, and tests for it.
- [Set up and tear down around tests](https://github.com/TrustBound/dream_test/blob/main/docs/guides/lifecycle-hooks.md): `before_all`, `before_each`, `after_each`, `after_all` and runner hooks, and what the report shows when one fails or hangs.
- [Share a context between tests](https://github.com/TrustBound/dream_test/blob/main/docs/guides/context-aware-tests.md): pass a typed value to every test, and start a resource once with `context.setup`.
- [Choose and read the test output](https://github.com/TrustBound/dream_test/blob/main/docs/guides/reporters.md): the BDD, progress and JSON reporters, a reporter of your own for CI, and reporter crashes.
- [Lock down large output with snapshots](https://github.com/TrustBound/dream_test/blob/main/docs/guides/snapshot-testing.md): snapshot files, a changed snapshot, and how to update one.
- [Write Gherkin features](https://github.com/TrustBound/dream_test/blob/main/docs/guides/gherkin-bdd.md): features in Gleam and in `.feature` files, Rules and Examples, a shared server, and tests for your steps.
- [Run a large suite fast and predictably](https://github.com/TrustBound/dream_test/blob/main/docs/guides/runner-and-execution.md): concurrency, timeouts, suites with their own settings, and every case that gives exit status 1.
- [Measure line coverage and gate CI on it](https://github.com/TrustBound/dream_test/blob/main/docs/guides/coverage.md): the coverage table, minimums, exclusions with reasons, report files and coverage from servers.
- [Publish a coverage badge from your own CI](https://github.com/TrustBound/dream_test/blob/main/docs/guides/coverage-badge.md): a live badge from your own GitHub Actions workflow, with no outside service.
- [Test a program that ends the BEAM](https://github.com/TrustBound/dream_test/blob/main/docs/guides/testing-commands.md): run a command-line `main` in a new BEAM, check its exit code, stdout and stderr, and count the line that halts.
- [Mock at the system boundary](https://github.com/TrustBound/dream_test/blob/main/docs/guides/mock-at-the-boundary.md): why the tests keep the real code and change only what answers at the dependency boundary, and what a recording proves.
- [Test HTTP calls with recordings](https://github.com/TrustBound/dream_test/blob/main/docs/guides/recorded-http.md): record the calls of an API client one time, play them back in CI with no network, and keep the token out of the files.
- [Test database code with recorded queries](https://github.com/TrustBound/dream_test/blob/main/docs/guides/recorded-queries.md): record PostgreSQL queries one time, play them back with no database, and test a transaction.
- [Upgrade from Dream Test 2.x to 3.0.0](https://github.com/TrustBound/dream_test/blob/main/docs/guides/upgrading-to-3.md): every breaking change, with the 2.x code and the 3.0.0 code.
- [Reference](https://github.com/TrustBound/dream_test/blob/main/docs/guides/reference.md): every matcher, the runner settings, the rules of hook processes, the Gherkin rules and the helper modules.
- [API reference](https://hexdocs.pm/dream_test): every module and function on HexDocs

## Requirements

- Gleam 1.19.2 or newer (the version CI uses). Gleam 1.19 or later gives exact line numbers in coverage.
- Erlang/OTP 28 in CI. Dream Test runs on the BEAM only. Coverage needs Erlang/OTP 27 or later with the JIT.

## About Dream

[Dream](https://github.com/TrustBound/dream) is a collection of Gleam packages for building production web applications. Each package implements its standards completely, shares the same naming and style as the others, and is fully tested. TrustBound builds Dream for its own production systems and shares it in the hope that it helps yours.

Dream Test works on its own. You don't need the rest of Dream to use it.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT — see [LICENSE.md](LICENSE.md)
