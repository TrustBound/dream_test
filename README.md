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

Find the code that your tests never run. One line in your test `main` turns on coverage. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/coverage.md)

| Feature | What you get |
|---|---|
| 📈 **Line coverage** | See which lines your tests miss, file by file, right after your test results |
| 🎯 **Minimums** | Keep coverage from going down. The run fails below the percent that you set, for the project or for each file |
| 🙈 **Exclusions with reasons** | Leave out code that does not need a test, and the report shows the reason |
| 📤 **Every format** | Send coverage to your CI and to coverage services as LCOV, Cobertura XML or JSON. Read it as Markdown or as an HTML page of your code |
| 🔀 **Merged runs** | Measure the code of a server that your tests start, in the same report as your tests |
| 🧭 **Exact lines** | Each line in the report points to a line of your Gleam code, not to the generated Erlang. This needs Gleam 1.19 or later |

### Recorded tests

Test code that calls an API or a database, with no network and no database server. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/recorded-http.md)

| Feature | What you get |
|---|---|
| 🎙️ **Recorded HTTP calls** | Test your API client offline. The tests play back HTTP calls that Dream HTTP Client recorded |
| 🐘 **Recorded queries** | Test your database code with no PostgreSQL server. The tests play back queries that Dream Postgres recorded. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/recorded-queries.md) |
| 🔁 **One command to refresh** | When the API or the schema changes, one command records everything again |
| 🚫 **Clear misses** | A call with no recording fails, and shows the closest recording and what is different. You know what to record |

### Write tests

Write tests in the style that fits the code, and share setup between them. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/writing-tests.md)

| Feature | What you get |
|---|---|
| ⏱️ **Virtual clocks** | Call [`start_test_clock`](https://hexdocs.pm/dream_test/dream_test/clock.html#start_test_clock) inside any test, wait for a worker’s registration with `get_next_timer` and advance time without sleeping. Use the same interface with Erlang timers in production. [Test a retry worker](docs/guides/context-aware-tests.md#test-retries-with-a-virtual-clock) |
| 🧪 **Unit tests** | Put tests into named groups, so the output reads as a list of what your code does |
| 🥒 **Gherkin specs** | Write behavior as Given, When and Then scenarios that people who do not write code can read. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/gherkin-bdd.md) |
| 📸 **Snapshot testing** | Test big output, such as a page or a JSON document, with no hand-written checks. The first run saves the output, and later runs compare with it. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/snapshot-testing.md) |
| 🔄 **Lifecycle hooks** | Run setup and cleanup one time for a group, or around each test, so tests do not repeat it. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/lifecycle-hooks.md) |
| 🔗 **Shared context** | Start a resource such as a database one time, and give each test typed access to it. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/context-aware-tests.md) |
| 🏷️ **Tags** | Mark tests as slow, as integration, or with any label, and run only the tests that you want |
| 🖥️ **Command-line programs** | Test a program that exits. Check its exit code and its output, and count its lines in coverage. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/testing-commands.md) |

### Check values

Checks that read in order, from the value to the expected result. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/assertions-and-matchers.md)

| Feature | What you get |
|---|---|
| ⛓️ **Pipe-first assertions** | Write each check in the order that you read it: the value, the expected result, then the failure message |
| 📦 **Built-in matchers** | Check equality, booleans, options, results, lists, strings and numbers with no helper code |
| 🎁 **Unwrapping matchers** | Check that an option or a result holds a value, then check that value in the same chain |
| 🛠️ **Custom matchers** | Write checks for your own types that chain like the built-in checks. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/custom-matchers.md) |

### Run and report

Fast runs that finish when a test crashes, with output for people and for tools. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/runner-and-execution.md)

| Feature | What you get |
|---|---|
| ⚡ **Parallel execution** | Large suites finish faster. Tests run in parallel, up to a limit that you set |
| 🛡️ **Isolation** | A test that crashes fails alone, and the rest of the run continues |
| ⏱️ **Timeouts** | A test or a hook that hangs fails after its timeout, and the run continues |
| 🎯 **Run one test** | Each failure shows the command that runs only that test again |
| 🚨 **Exit status for CI** | CI sees a failed run only after every test finishes and all output is complete. The run then exits with status 1 |
| 📊 **Reporters** | Readable output for people, JSON for tools, or a reporter that you write. [Read more](https://github.com/TrustBound/dream_test/blob/main/docs/guides/reporters.md) |

## A Quick Example

### A first test module <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/guides/getting_started_first_test.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a> <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/docs/guides/getting-started.md#a-first-test-module-"><img align="right" alt="Guide: Write and run your first test" title="Guide: Write and run your first test" src="https://img.shields.io/badge/%F0%9F%93%96_read-guide-blue.svg?style=flat-square"></a>

```gleam
import dream_test/matchers.{match_equal, match_ok, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/unit.{describe, it}
import snippets.{add, divide}

pub fn tests() {
  describe("Calculator", [
    it("adds two numbers", fn() {
      // Act
      let actual_value = add(2, 3)

      // Assert
      actual_value
      |> should
      |> match_equal(5)
      |> require_match("2 + 3 should be 5")
    }),
    it("divides two numbers", fn() {
      // Act
      let actual_value = divide(10, 2)

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> match_equal(5)
      |> require_match("10 / 2 should be 5")
    }),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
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
- [Upgrade from 3.1 to 4.0](releases/release-4.0.0.md) with the full import, name and return type tables.
- [Upgrade from Dream Test 2.x to 4.0.0](https://github.com/TrustBound/dream_test/blob/main/docs/guides/upgrading-to-3.md): every breaking change, with the 2.x code and the 4.0.0 code.
- [Reference](https://github.com/TrustBound/dream_test/blob/main/docs/guides/reference.md): every matcher, the runner settings, the rules of hook processes, the Gherkin rules and the helper modules.
- [API reference](https://hexdocs.pm/dream_test): every module and function on HexDocs

## Requirements

- Gleam 1.19.2 or newer (the version CI uses). Gleam 1.19 or later gives exact line numbers in coverage.
- Erlang/OTP 28 in CI. Dream Test runs on the BEAM only. Coverage needs Erlang/OTP 27 or later with the JIT.

## About Dream

[Dream](https://github.com/TrustBound/dream) is a collection of Gleam packages for building production web applications. Each package implements its standards completely and is fully tested. All of them share one naming style. TrustBound builds Dream for its own production systems and shares it in the hope that it helps yours.

Dream Test works on its own. You don't need the rest of Dream to use it.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT — see [LICENSE.md](LICENSE.md)
