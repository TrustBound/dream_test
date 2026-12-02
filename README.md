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

See which lines your tests never run, with one line of setup. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/coverage.md).

| Feature | What you get |
|---|---|
| 📈 **Line coverage** | After your results, a table shows how much of each file your tests ran, and which lines they missed |
| 🎯 **Minimums** | The run fails when coverage drops below the level you set, for the whole project or for each file |
| 🙈 **Exclusions with reasons** | Leave out code that has no need of a test, and the report says why |
| 📤 **Every format** | Reports that CI tools and coverage services read, and a web page of your code marked line by line |
| 🔀 **Merged runs** | Code that runs in a server or in a separate program counts too, in the same report |
| 🧭 **Exact lines** | Each line in the report is a line of your Gleam code, on Gleam 1.19 or later |

### Recorded tests

Test code that calls an API or a database, with no network and no database running. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/recorded-http.md).

| Feature | What you get |
|---|---|
| 🎙️ **Recorded HTTP calls** | Test your API client offline, with calls that Dream HTTP Client recorded |
| 🐘 **Recorded queries** | Test your database code with no PostgreSQL, with queries that Dream Postgres recorded. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/recorded-queries.md) |
| 🔁 **One command to refresh** | Record once against the real service, and every later run plays the recordings back |
| 🚫 **Clear misses** | A call with no recording fails, and shows the closest recording and what is different |

### Write tests

Plain tests, specs in plain language, and snapshots, with setup you share. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/writing-tests.md).

| Feature | What you get |
|---|---|
| 🧪 **Unit tests** | Group related tests, and give each one a name that reads like a sentence |
| 🥒 **Gherkin specs** | Describe behavior in plain language that people outside engineering can read. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/gherkin-bdd.md) |
| 📸 **Snapshot testing** | Check big output against a saved copy, and see exactly what changed. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/snapshot-testing.md) |
| 🔄 **Setup and cleanup** | Run code before and after each test or each group, so every test starts clean. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/lifecycle-hooks.md) |
| 🔗 **Shared context** | Start a resource such as a database once, and give it to every test that needs it. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/context-aware-tests.md) |
| 🏷️ **Tags** | Label your tests, and run only the ones you want |
| 🖥️ **Command-line programs** | Test a program that exits, and check its exit code and everything it printed. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/testing-commands.md) |

### Check values

Checks that read from top to bottom, like a sentence. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/assertions-and-matchers.md).

| Feature | What you get |
|---|---|
| ⛓️ **Pipe-first assertions** | Pass a value through one check after another, in the order you read them |
| 📦 **Built-in matchers** | Ready-made checks for equal values, true or false, optional values, results, lists, text and numbers |
| 🎁 **Unwrapping matchers** | Check that a value is there, then keep checking what is inside it |
| 🛠️ **Custom matchers** | Write checks for your own types that read like the built-in ones. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/custom-matchers.md) |

### Run and report

Fast runs that one bad test can't stop, with output in the form you want. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/runner-and-execution.md).

| Feature | What you get |
|---|---|
| ⚡ **Parallel execution** | Tests run at the same time, and you choose how many at once |
| 🛡️ **Isolation** | A test that crashes fails on its own, and the rest of the run goes on |
| ⏱️ **Timeouts** | A test that hangs fails after a time limit that you set |
| 🎯 **Run one test** | Each failed test shows the command that runs only that test |
| 🚨 **Exit status for CI** | A failed run fails your CI build, and only after every test ran and all output is written |
| 📊 **Reporters** | Output for people to read, JSON for your tools, or your own format. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/reporters.md) |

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
