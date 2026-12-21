import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/summary.{Counts}
import dream_test/suite.{type TestSuite}
import dream_test/types.{
  type RunReport, type Status, type TestResult, Failed, Passed, Skipped,
  TestResult, Unit, run_report,
}
import dream_test/unit.{describe, it}
import snippets/doc/reporters/summary/count.{failed_count}
import snippets/doc/reporters/summary/counts.{count_two_results}
import snippets/doc/reporters/summary/format.{summary_line_with_skipped}
import snippets/doc/reporters/summary/format_in_color.{print_summary_in_color}
import snippets/doc/reporters/summary/module.{summary_line}
import snippets_child_vm.{ChildRun, it_runs_in_child_vm, run}

pub fn tests() -> TestSuite {
  describe("Doc examples: reporters/summary", [
    it("summary_line gives the line for three results", fn() {
      // Act
      let line = summary_line(three_results())

      // Assert
      line
      |> should
      |> match_equal("Summary: 3 run, 1 failed, 2 passed in 12ms\n")
      |> require_match("expected the summary line of three results")
    }),
    it("count_two_results counts one passed and one failed", fn() {
      // Act
      let result =
        count_two_results(
          result_with("a", Passed, 0),
          result_with("b", Failed, 0),
        )

      // Assert
      result
      |> should
      |> match_equal(Counts(
        run: 2,
        passed: 1,
        failed: 1,
        skipped: 0,
        pending: 0,
        timed_out: 0,
        setup_failed: 0,
        teardown_failed: 0,
        setup_stopped: 0,
        duration_ms: 0,
      ))
      |> require_match("expected the counts of two results")
    }),
    it("failed_count gives one failed test", fn() {
      // Act
      let failed = failed_count(three_results())

      // Assert
      failed
      |> should
      |> match_equal(1)
      |> require_match("expected one failed test")
    }),
    it("summary_line_with_skipped adds the skipped count", fn() {
      // Arrange
      let report =
        report_of([
          result_with("a", Passed, 5),
          result_with("b", Passed, 4),
          result_with("c", Failed, 3),
          result_with("d", Skipped, 0),
        ])

      // Act
      let line = summary_line_with_skipped(report)

      // Assert
      line
      |> should
      |> match_equal("Summary: 4 run, 1 failed, 2 passed, 1 skipped in 12ms\n")
      |> require_match("expected the summary line with one skipped test")
    }),
    it_runs_in_child_vm(
      "print_summary_in_color prints the coloured summary line",
      fn() {
        // Act
        let result =
          run(
            "snippets/doc/reporters/summary/tests",
            "print_summary_of_three_results_in_color",
          )

        // Assert
        result
        |> should
        |> match_equal(
          Ok(ChildRun(
            status: 0,
            output: "\u{1b}[1m\u{1b}[36mSummary: \u{1b}[0m\u{1b}[0m\u{1b}[36m3\u{1b}[0m run, \u{1b}[31m1\u{1b}[0m failed, \u{1b}[32m2\u{1b}[0m passed in \u{1b}[36m12ms\u{1b}[0m\n",
            error_output: "",
          )),
        )
        |> require_match("expected the coloured summary line")
      },
    ),
  ])
}

/// For the child VM: print the summary of three results in colour.
pub fn print_summary_of_three_results_in_color() -> Nil {
  print_summary_in_color(three_results())
}

fn result_with(name: String, status: Status, duration_ms: Int) -> TestResult {
  TestResult(
    name: name,
    groups: ["Example"],
    status: status,
    duration_ms: duration_ms,
    tags: [],
    failures: [],
    kind: Unit,
  )
}

fn report_of(results: List(TestResult)) -> RunReport {
  run_report(tests: results, hook_failures: [], reporter_crashes: [])
}

fn three_results() -> RunReport {
  report_of([
    result_with("a", Passed, 5),
    result_with("b", Passed, 4),
    result_with("c", Failed, 3),
  ])
}
