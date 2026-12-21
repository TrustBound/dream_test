//// Black-box tests of the custom results reporter,
//// `reporter_types.Custom(render)`.

import dream_test/child_timeout.{with_child_timeout}
import dream_test/coverage_runner_mains.{crash_render, custom_report}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd.{set_summary_only}
import dream_test/reporters/json
import dream_test/reporters/types.{type ResultsReporter, Custom} as _
import dream_test/runner.{Output, output, run, set_results_reporters}
import dream_test/suite.{type TestSuite}
import dream_test/types.{
  type RunReport, AssertionOk, ReporterCrash, failed, get_reporter_crashes,
}
import dream_test/unit.{describe, it}
import gleam/bool
import gleam/erlang/process.{type Subject, new_subject, receive, self, send}
import gleam/int
import gleam/list.{last, length, map, reverse}
import gleam/string.{split, starts_with}

pub fn tests() {
  describe("dream_test/reporters/types Custom", [
    it("writes the custom report of a failing run", fn() {
      // Act
      let actual_value =
        run_and_record([failing_suite()], [
          Custom(custom_report),
        ])

      // Assert
      actual_value
      |> should
      |> match_equal(["Custom report: 1 passed, 1 failed\n"])
      |> require_match("expected the custom report of one pass and one fail")
    }),

    it("writes the custom report of a passing run", fn() {
      // Act
      let actual_value =
        run_and_record([passing_suite()], [
          Custom(custom_report),
        ])

      // Assert
      actual_value
      |> should
      |> match_equal(["Custom report: 1 passed, 0 failed\n"])
      |> require_match("expected the custom report of one pass")
    }),

    it("writes each report in list order with the BDD and JSON reports", fn() {
      // Act
      let actual_value =
        run_and_record([passing_suite()], [
          Custom(first_report),
          bdd.new() |> set_summary_only(),
          json.new(),
          Custom(custom_report),
        ])
        |> map(report_kind)

      // Assert
      actual_value
      |> should
      |> match_equal([
        "first report\n",
        "bdd",
        "json",
        "Custom report: 1 passed, 0 failed\n",
      ])
      |> require_match("expected the four reports in list order")
    }),

    it("writes a named error for a crashed reporter and runs the next", fn() {
      // Act
      let actual_value =
        run_and_record_streams([passing_suite()], [
          Custom(crash_render),
          Custom(custom_report),
        ])

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(
          "error",
          "\nResults reporter failed\n"
            <> "  The Custom results reporter at position 1 in runner.results_reporters crashed: error:custom_render_crashed\n"
            <> "  Reason: its render function crashed, so this reporter wrote no report.\n"
            <> "  Fix: make the render function return a String for every RunReport.\n"
            <> "\n",
        ),
        #("out", "Custom report: 1 passed, 0 failed\n"),
      ])
      |> require_match("expected the crash error, then the next report")
    }),

    it("names the position of the crashed reporter in the list", fn() {
      // Act
      let actual_value =
        run_and_record_streams([passing_suite()], [
          Custom(first_report),
          Custom(crash_render),
        ])
        |> map(stream_and_first_line)

      // Assert
      actual_value
      |> should
      |> match_equal([
        #("out", "first report"),
        #(
          "error",
          "  The Custom results reporter at position 2 in runner.results_reporters crashed: error:custom_render_crashed",
        ),
      ])
      |> require_match(
        "expected the first report, then the error for position 2",
      )
    }),

    it("fails the run report when a reporter crashes", fn() {
      // Act
      let actual_value =
        run_without_output([passing_suite()], [
          Custom(crash_render),
        ])
        |> failed

      // Assert
      actual_value
      |> should
      |> match_equal(True)
      |> require_match("a crashed reporter should fail the run")
    }),

    it("keeps the position and the reason of each crash in the report", fn() {
      // Act
      let actual_value =
        run_without_output([passing_suite()], [
          Custom(first_report),
          Custom(crash_render),
          Custom(crash_render),
        ])
        |> get_reporter_crashes

      // Assert
      actual_value
      |> should
      |> match_equal([
        ReporterCrash(position: 2, reason: "error:custom_render_crashed"),
        ReporterCrash(position: 3, reason: "error:custom_render_crashed"),
      ])
      |> require_match("expected the crashes at positions 2 and 3")
    }),

    it("gives a later reporter the report without the earlier crash", fn() {
      // Act
      let actual_value =
        run_and_record_streams([passing_suite()], [
          Custom(crash_render),
          Custom(crash_count_report),
        ])
        |> last

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(#("out", "crashes in the report: 0\n")))
      |> require_match("expected the second reporter to see no crash")
    }),

    it("keeps the full reason of a long crash in the report", fn() {
      // Act
      let actual_value =
        run_without_output([passing_suite()], [
          Custom(crash_render_with_long_reason),
        ])
        |> get_reporter_crashes

      // Assert
      actual_value
      |> should
      |> match_equal([
        ReporterCrash(position: 1, reason: long_crash_reason()),
      ])
      |> require_match("expected the full reason of the crash")
    }),

    it("writes a long crash reason on one line, cut at 200 characters", fn() {
      // Act
      let actual_value =
        run_and_record_streams([passing_suite()], [
          Custom(crash_render_with_long_reason),
        ])

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(
          "error",
          "\nResults reporter failed\n"
            <> "  The Custom results reporter at position 1 in runner.results_reporters crashed: "
            <> "error:{long_reason,[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22, 23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41, 42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60, 61,62,"
            <> " ... (cut at 200 characters, and types.report_reporter_crashes has the full reason)\n"
            <> "  Reason: its render function crashed, so this reporter wrote no report.\n"
            <> "  Fix: make the render function return a String for every RunReport.\n"
            <> "\n",
        ),
      ])
      |> require_match("expected the reason on one line, cut at 200 characters")
    }),

    it("calls render in the process of the run", fn() {
      // Arrange
      let run_process = self()

      // Act
      let actual_value =
        run_and_record([passing_suite()], [
          Custom(fn(_report) {
            "render ran in the process of the run: "
            <> bool.to_string(self() == run_process)
            <> "\n"
          }),
        ])

      // Assert
      actual_value
      |> should
      |> match_equal(["render ran in the process of the run: True\n"])
      |> require_match("expected render to run in the process of the run")
    }),

    it("writes a named error for a reporter that throws", fn() {
      // Act
      let actual_value =
        run_and_record_streams([passing_suite()], [
          Custom(throw_render),
        ])
        |> map(stream_and_first_line)

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(
          "error",
          "  The Custom results reporter at position 1 in runner.results_reporters crashed: throw:custom_render_thrown",
        ),
      ])
      |> require_match("expected the named error for the throw")
    }),

    it("writes a named error for a reporter that exits", fn() {
      // Act
      let actual_value =
        run_and_record_streams([passing_suite()], [
          Custom(exit_render),
        ])
        |> map(stream_and_first_line)

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(
          "error",
          "  The Custom results reporter at position 1 in runner.results_reporters crashed: exit:custom_render_exited",
        ),
      ])
      |> require_match("expected the named error for the exit")
    }),

    it("keeps the class of a throw and of an exit in the crash reason", fn() {
      // Act
      let actual_value =
        run_without_output([passing_suite()], [
          Custom(throw_render),
          Custom(exit_render),
        ])
        |> get_reporter_crashes

      // Assert
      actual_value
      |> should
      |> match_equal([
        ReporterCrash(position: 1, reason: "throw:custom_render_thrown"),
        ReporterCrash(position: 2, reason: "exit:custom_render_exited"),
      ])
      |> require_match("expected the throw and the exit with their classes")
    }),

    it("drops the normal output of a silent run and writes the crash", fn() {
      // Act
      let actual_value =
        run_main_in_new_vm(
          "dream_test@coverage_runner_mains",
          "silent_run_with_crashing_custom_reporter",
        )

      // Assert
      actual_value
      |> should
      |> match_equal(#(
        0,
        "\nResults reporter failed\n"
          <> "  The Custom results reporter at position 3 in runner.results_reporters crashed: error:custom_render_crashed\n"
          <> "  Reason: its render function crashed, so this reporter wrote no report.\n"
          <> "  Fix: make the render function return a String for every RunReport.\n"
          <> "\n",
      ))
      |> require_match(
        "expected no BDD or custom report, only the crash error, and exit status 0",
      )
    })
      |> with_child_timeout,

    it("prints the custom report, then exits 1, for a failed run", fn() {
      // Act
      let actual_value =
        run_main_in_new_vm(
          "dream_test@coverage_runner_mains",
          "custom_reporter_failed_run_with_exit_on_failure",
        )

      // Assert
      actual_value
      |> should
      |> match_equal(#(1, "Custom report: 0 passed, 1 failed\n"))
      |> require_match("expected the custom report and exit status 1")
    })
      |> with_child_timeout,
  ])
}

@external(erlang, "dream_test_coverage_test_ffi", "run_main_in_new_vm")
fn run_main_in_new_vm(module: String, function: String) -> #(Int, String)

@external(erlang, "dream_test_reporter_test_ffi", "crash_render_with_long_reason")
fn crash_render_with_long_reason(report: RunReport) -> String

@external(erlang, "dream_test_reporter_test_ffi", "throw_render")
fn throw_render(report: RunReport) -> String

@external(erlang, "dream_test_reporter_test_ffi", "exit_render")
fn exit_render(report: RunReport) -> String

/// The full reason of `crash_render_with_long_reason`: the class and the
/// reason, as `io_lib:format("~p:~p", ...)` writes them, on seven lines.
fn long_crash_reason() -> String {
  "error:{long_reason,[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,\n"
  <> "                    23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,\n"
  <> "                    42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,\n"
  <> "                    61,62,63,64,65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,\n"
  <> "                    80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95,96,97,98,\n"
  <> "                    99,100,101,102,103,104,105,106,107,108,109,110,111,112,\n"
  <> "                    113,114,115,116,117,118,119,120]}"
}

/// Run `suites` with `reporters` and an output that keeps nothing, and
/// return the run report.
fn run_without_output(
  suites: List(TestSuite),
  reporters: List(ResultsReporter),
) -> RunReport {
  runner.new(suites)
  |> set_results_reporters(reporters)
  |> output(Output(out: discard, error: discard))
  |> run()
}

fn discard(_text: String) -> Nil {
  Nil
}

/// A custom report that gives the number of crashed reporters in the
/// report that it gets.
fn crash_count_report(report: RunReport) -> String {
  "crashes in the report: "
  <> int.to_string(length(get_reporter_crashes(report)))
  <> "\n"
}

fn first_report(_report: RunReport) -> String {
  "first report\n"
}

/// The text itself for a custom report, or the reporter that wrote it.
fn report_kind(text: String) -> String {
  case
    starts_with(text, "Summary:"),
    starts_with(text, "{\"version\":\"2.0\"")
  {
    True, _ -> "bdd"
    False, True -> "json"
    False, False -> text
  }
}

fn passing_suite() {
  describe("passing", [
    it("passes", fn() {
      // Act
      let outcome = AssertionOk

      // Assert
      Ok(outcome)
    }),
  ])
}

fn failing_suite() {
  describe("mixed", [
    it("passes", fn() {
      // Act
      let outcome = AssertionOk

      // Assert
      Ok(outcome)
    }),
    it("fails", fn() {
      // Act
      let failure = "this test fails"

      // Assert
      Error(failure)
    }),
  ])
}

/// Run `suites` with `reporters`, and return every text that the runner
/// wrote to its output, oldest first.
fn run_and_record(
  suites: List(TestSuite),
  reporters: List(ResultsReporter),
) -> List(String) {
  let subject = new_subject()
  let _report =
    runner.new(suites)
    |> set_results_reporters(reporters)
    |> output(
      Output(out: fn(text) { send(subject, text) }, error: fn(text) {
        send(subject, text)
      }),
    )
    |> run()
  received(subject)
}

fn received(subject: Subject(a)) -> List(a) {
  received_loop(subject, [])
}

fn received_loop(subject: Subject(a), collected: List(a)) -> List(a) {
  case receive(subject, 0) {
    Ok(text) -> received_loop(subject, [text, ..collected])
    Error(Nil) -> reverse(collected)
  }
}

/// Run `suites` with `reporters`, and return every text that the runner
/// wrote, oldest first, each with the stream it went to: "out" or "error".
fn run_and_record_streams(
  suites: List(TestSuite),
  reporters: List(ResultsReporter),
) -> List(#(String, String)) {
  let subject = new_subject()
  let _report =
    runner.new(suites)
    |> set_results_reporters(reporters)
    |> output(
      Output(out: fn(text) { send_out(subject, text) }, error: fn(text) {
        send_error(subject, text)
      }),
    )
    |> run()
  received(subject)
}

fn send_out(subject: Subject(#(String, String)), text: String) -> Nil {
  send(subject, #("out", text))
}

fn send_error(subject: Subject(#(String, String)), text: String) -> Nil {
  send(subject, #("error", text))
}

/// The stream and the first line of a text that is not blank.
fn stream_and_first_line(entry: #(String, String)) -> #(String, String) {
  let #(stream, text) = entry
  #(stream, first_line(split(text, "\n")))
}

fn first_line(lines: List(String)) -> String {
  case lines {
    [] -> ""
    ["", ..rest] -> first_line(rest)
    ["Results reporter failed", ..rest] -> first_line(rest)
    [line, ..] -> line
  }
}
