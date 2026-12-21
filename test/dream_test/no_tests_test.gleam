//// Tests of a run that runs no test: it fails, every text reporter says
//// so after the summary line, and `runner.allow_no_tests` restores the
//// passing run.

import dream_test/child_timeout.{with_child_timeout}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/parallel.{ParallelConfig}
import dream_test/reporters/bdd.{render}
import dream_test/reporters/gherkin
import dream_test/reporters/json
import dream_test/reporters/summary.{format_in_color}
import dream_test/reporters/types.{
  type BddOutputMode, BddFailuresOnly, BddFull, BddReporterConfig,
  BddSummaryOnly,
} as _
import dream_test/runner.{
  type Output, type TestInfo, Output, add_suites_with_config, output,
  set_results_reporters, set_test_filter, silent,
}
import dream_test/types.{AssertionOk, Passed, Skipped, has_failed_without_tests}
import dream_test/unit.{describe, it, pending, skip}
import fixtures/test_results.{make_test, report_of}
import gleam/erlang/process.{type Subject, new_subject, receive, send}
import gleam/list.{reverse}
import gleam/string.{contains}

pub fn tests() {
  describe("a run that runs no test", [
    it("a filter that keeps no test ends the program with status 1", fn() {
      // Act
      let run =
        run_main_in_new_vm("dream_test@no_tests_mains", "filter_keeps_nothing")

      // Assert
      run
      |> should
      |> match_equal(#(1, "\n" <> empty_summary_line <> no_tests_line))
      |> require_match("an empty filtered run should fail with the line")
    })
      |> with_child_timeout,

    it("a runner with no suites ends the program with status 1", fn() {
      // Act
      let run = run_main_in_new_vm("dream_test@no_tests_mains", "no_suites")

      // Assert
      run
      |> should
      |> match_equal(#(1, "\n" <> empty_summary_line <> no_tests_line))
      |> require_match("an empty runner should fail with the line")
    })
      |> with_child_timeout,

    it(
      "set_allow_no_tests keeps exit status 0 and the output of a passing run",
      fn() {
        // Act
        let run =
          run_main_in_new_vm(
            "dream_test@no_tests_mains",
            "filter_keeps_nothing_allowed",
          )

        // Assert
        run
        |> should
        |> match_equal(#(0, "\n" <> empty_summary_line))
        |> require_match("an allowed empty run should pass with no line")
      },
    )
      |> with_child_timeout,

    it("the runner gives the reporters a report that fails with no tests", fn() {
      // Arrange
      let lines = new_subject()

      // Act
      let _ =
        runner.new([])
        |> set_results_reporters([bdd.new()])
        |> output(capture_output(lines))
        |> runner.run()

      // Assert
      received(lines)
      |> should
      |> match_equal(["\n" <> empty_summary_line <> no_tests_line])
      |> require_match("the BDD report should end with the no tests line")
    }),

    it(
      "set_allow_no_tests gives the reporters the report of a passing run",
      fn() {
        // Arrange
        let lines = new_subject()

        // Act
        let _ =
          runner.new([])
          |> set_results_reporters([bdd.new()])
          |> runner.set_allow_no_tests()
          |> output(capture_output(lines))
          |> runner.run()

        // Assert
        received(lines)
        |> should
        |> match_equal(["\n" <> empty_summary_line])
        |> require_match("the BDD report should have no no tests line")
      },
    ),

    it("set_allow_no_tests returns a report that has not failed", fn() {
      // Act
      let report =
        runner.new([])
        |> runner.set_allow_no_tests()
        |> silent()
        |> runner.run()

      // Assert
      types.failed(report)
      |> should
      |> match_equal(False)
      |> require_match("an allowed empty run should not fail")
    }),

    it("types.set_allow_no_tests makes a report with no test pass", fn() {
      // Arrange
      let report = report_of([]) |> types.set_allow_no_tests

      // Act
      let failed = types.failed(report)

      // Assert
      failed
      |> should
      |> match_equal(False)
      |> require_match("an allowed empty report should not fail")
    }),

    it("types.has_failed_without_tests is False for a report with a test", fn() {
      // Arrange
      let report = report_of([make_test("passes", Passed)])

      // Act
      let failed = has_failed_without_tests(report)

      // Assert
      failed
      |> should
      |> match_equal(False)
      |> require_match("a report with a test did not fail with no tests")
    }),

    it(
      "types.has_failed_without_tests is False for an allowed empty report",
      fn() {
        // Arrange
        let report = report_of([]) |> types.set_allow_no_tests

        // Act
        let failed = has_failed_without_tests(report)

        // Assert
        failed
        |> should
        |> match_equal(False)
        |> require_match("an allowed empty report did not fail with no tests")
      },
    ),

    it("summary.format of an allowed empty report has no line", fn() {
      // Act
      let text = summary.format(report_of([]) |> types.set_allow_no_tests)

      // Assert
      text
      |> should
      |> match_equal(empty_summary_line)
      |> require_match("an allowed empty run should give only the summary")
    }),

    it("types.failed is True for a report with no test result", fn() {
      // Arrange
      let report = report_of([])

      // Act
      let failed = types.failed(report)

      // Assert
      failed
      |> should
      |> match_equal(True)
      |> require_match("a report with no test should fail")
    }),

    it("the report of runner.new([]) has failed", fn() {
      // Act
      let report = runner.new([]) |> silent() |> runner.run()

      // Assert
      types.failed(report)
      |> should
      |> match_equal(True)
      |> require_match("a run of no suites should fail")
    }),

    it(
      "a filtered run of a suite with its own config that keeps nothing fails",
      fn() {
        // Arrange
        let config = ParallelConfig(max_concurrency: 1, default_timeout_ms: 500)

        // Act
        let report =
          runner.new([])
          |> add_suites_with_config(config, [cart_tests()])
          |> set_test_filter(keep_no_test)
          |> silent()
          |> runner.run()

        // Assert
        types.failed(report)
        |> should
        |> match_equal(True)
        |> require_match("a filtered run with a suite config should fail")
      },
    ),

    it("a run where every test is skipped or pending passes", fn() {
      // Arrange
      let suite =
        describe("Cart", [
          skip("removes an item", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
          pending("applies a discount"),
        ])

      // Act
      let report = runner.new([suite]) |> silent() |> runner.run()

      // Assert
      types.failed(report)
      |> should
      |> match_equal(False)
      |> require_match("skipped and pending tests are tests that ran")
    }),

    it("a report with one skipped test has not failed", fn() {
      // Arrange
      let report = report_of([make_test("later", Skipped)])

      // Act
      let failed = types.failed(report)

      // Assert
      failed
      |> should
      |> match_equal(False)
      |> require_match("a skipped test is a test that ran")
    }),

    it("summary.format adds the line after the summary line", fn() {
      // Act
      let text = summary.format(report_of([]))

      // Assert
      text
      |> should
      |> match_equal(empty_summary_line <> no_tests_line)
      |> require_match("the summary should end with the no tests line")
    }),

    it("summary.format_in_color shows the line in red", fn() {
      // Act
      let text = format_in_color(report_of([]))

      // Assert
      text
      |> should
      |> match_equal(
        "\u{1b}[1m\u{1b}[36mSummary: \u{1b}[0m\u{1b}[0m\u{1b}[36m0\u{1b}[0m run, \u{1b}[31m0\u{1b}[0m failed, \u{1b}[32m0\u{1b}[0m passed in \u{1b}[36m0ms\u{1b}[0m\n"
        <> "\u{1b}[31mNo tests ran. The filter or the suites selected no test. To allow an empty run, use runner.allow_no_tests().\u{1b}[0m\n",
      )
      |> require_match("the no tests line should be red")
    }),

    it("the BDD reporter shows the line after the summary line", fn() {
      // Act
      let text = render(bdd_config(BddFull), report_of([]))

      // Assert
      text
      |> should
      |> match_equal("\n" <> empty_summary_line <> no_tests_line)
      |> require_match("the full BDD report should end with the line")
    }),

    it("the failures-only BDD reporter shows the line", fn() {
      // Act
      let text = render(bdd_config(BddFailuresOnly), report_of([]))

      // Assert
      text
      |> should
      |> match_equal("\n" <> empty_summary_line <> no_tests_line)
      |> require_match("the failures-only report should end with the line")
    }),

    it("the summary-only BDD reporter shows the line", fn() {
      // Act
      let text = render(bdd_config(BddSummaryOnly), report_of([]))

      // Assert
      text
      |> should
      |> match_equal(empty_summary_line <> no_tests_line)
      |> require_match("the summary-only report should end with the line")
    }),

    it("bdd.format shows the line", fn() {
      // Act
      let text = bdd.format(report_of([]))

      // Assert
      text
      |> should
      |> match_equal("\n" <> empty_summary_line <> no_tests_line)
      |> require_match("bdd.format should end with the line")
    }),

    it("the Gherkin reporter shows the line", fn() {
      // Act
      let text = gherkin.format(report_of([]))

      // Assert
      text
      |> should
      |> match_equal("\n" <> empty_summary_line <> no_tests_line)
      |> require_match("the Gherkin report should end with the line")
    }),

    it("the JSON reporter writes no text line, only a total of 0", fn() {
      // Act
      let text = json.format(report_of([]))

      // Assert
      contains(text, "No tests ran")
      |> should
      |> match_equal(False)
      |> require_match("the JSON report should stay JSON")
    }),
  ])
}

@external(erlang, "dream_test_coverage_test_ffi", "run_main_in_new_vm")
fn run_main_in_new_vm(module: String, function: String) -> #(Int, String)

const no_tests_line =
  "No tests ran. The filter or the suites selected no test. To allow an empty run, use runner.allow_no_tests().\n"

const empty_summary_line = "Summary: 0 run, 0 failed, 0 passed in 0ms\n"

fn cart_tests() {
  describe("Cart", [
    it("starts empty", fn() {
      // Act
      let outcome = AssertionOk

      // Assert
      Ok(outcome)
    }),
  ])
}

fn keep_no_test(_info: TestInfo) -> Bool {
  False
}

fn bdd_config(mode: BddOutputMode) {
  BddReporterConfig(color: False, mode: mode)
}

fn capture_output(lines: Subject(String)) -> Output {
  Output(out: fn(text) { send(lines, text) }, error: fn(text) {
    send(lines, text)
  })
}

/// Every message in `subject`'s queue, oldest first.
fn received(subject: Subject(String)) -> List(String) {
  received_loop(subject, [])
}

fn received_loop(
  subject: Subject(String),
  collected: List(String),
) -> List(String) {
  case receive(subject, 0) {
    Ok(text) -> received_loop(subject, [text, ..collected])
    Error(Nil) -> reverse(collected)
  }
}
