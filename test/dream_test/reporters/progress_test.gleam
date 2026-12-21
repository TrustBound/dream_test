import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/progress.{
  RunFinishedProgress, RunStartedProgress, TestFinishedProgress, new, render,
}
import dream_test/types.{type TestResult, Passed, TestResult, Unit}
import dream_test/unit.{describe, group, it}
import gleam/list.{map}
import gleam/option.{type Option, None, Some}
import gleam/string.{contains, length, repeat}

pub fn tests() {
  describe("dream_test/reporters/progress", [
    group("render", [
      it("gives the label parent › leaf for a deep test", fn() {
        // Act
        let actual_value =
          render(
            40,
            TestFinishedProgress(
              completed: 1,
              total: 2,
              result: passed(["root", "group"], "leaf"),
            ),
          )

        // Assert
        actual_value
        |> should
        |> match_equal("1/2 [████████░░░░░░░░] 50% group › leaf ")
        |> require_match("the label should be the parent and the leaf")
      }),

      it("gives the leaf alone for a test with one name", fn() {
        // Act
        let actual_value =
          render(
            40,
            TestFinishedProgress(
              completed: 1,
              total: 2,
              result: passed([], "leaf"),
            ),
          )

        // Assert
        actual_value
        |> should
        |> match_equal("1/2 [████████████░░░░░░░░░░░░] 50% leaf ")
        |> require_match("the label should be the leaf")
      }),

      it("uses 20 columns when it gets fewer", fn() {
        // Act
        let actual_value = render(5, RunStartedProgress(total: 2))

        // Assert
        actual_value
        |> should
        |> match_equal("0/2 [░░░░░░░░░░] 0% ")
        |> require_match("the line should be 20 columns wide")
      }),

      it("shows a total of 0 as 0/0 with nothing left to run", fn() {
        // Act
        let actual_value = render(30, RunStartedProgress(total: 0))

        // Assert
        actual_value
        |> should
        |> match_equal("0/0 [" <> repeat("█", 18) <> "] 100% ")
        |> require_match("a total of 0 should show as 0/0 and 100%")
      }),

      it("shows no more completed tests than the total", fn() {
        // Act
        let actual_value =
          render(
            30,
            RunFinishedProgress(
              completed: 5,
              total: 2,
              teardown_failed: 0,
              setup_stopped: 0,
            ),
          )

        // Assert
        actual_value
        |> should
        |> match_equal("2/2 [█████████████] 100% done ")
        |> require_match("the completed count should stop at the total")
      }),

      it("cuts a long label at the line width", fn() {
        // Act
        let actual_value =
          render(
            20,
            TestFinishedProgress(
              completed: 1,
              total: 1,
              result: passed(
                ["a very long group name"],
                "a very long test name",
              ),
            ),
          )

        // Assert
        actual_value
        |> should
        |> match_equal("1/1 [██████████] 100")
        |> require_match("the line should stop at 20 columns")
      }),

      it("counts the teardown failures on the last line", fn() {
        // Act
        let actual_value =
          render(
            50,
            RunFinishedProgress(
              completed: 2,
              total: 2,
              teardown_failed: 1,
              setup_stopped: 0,
            ),
          )

        // Assert
        actual_value
        |> should
        |> match_equal("2/2 [██████████████] 100% done, 1 teardown failed ")
        |> require_match("the last line should count the teardown failures")
      }),

      it("counts failed teardown hooks and stopped setups apart", fn() {
        // Act
        let actual_value =
          render(
            80,
            RunFinishedProgress(
              completed: 2,
              total: 2,
              teardown_failed: 1,
              setup_stopped: 2,
            ),
          )
          |> contains("] 100% done, 1 teardown failed, 2 setup stopped ")

        // Assert
        actual_value
        |> should
        |> match_equal(True)
        |> require_match("the last line should show both counts")
      }),
    ]),

    group("line", [
      it("gives an empty bar when the run starts", fn() {
        // Act
        let actual_value =
          with_terminal_columns(30, fn() {
            progress.line(new(), RunStartedProgress(total: 4))
          })

        // Assert
        actual_value
        |> should
        |> match_equal("\r0/4 [░░░░░░░░░░░░░░░░░░░░] 0% ")
        |> require_match("the first line should show 0 of 4")
      }),

      it("names the test that finished", fn() {
        // Act
        let actual_value =
          with_terminal_columns(30, fn() {
            progress.line(
              new(),
              TestFinishedProgress(
                completed: 1,
                total: 2,
                result: passed(["root"], "test"),
              ),
            )
          })

        // Assert
        actual_value
        |> should
        |> match_equal("\r1/2 [█████░░░░░] 50% root › te")
        |> require_match("a test line should name the test")
      }),

      it("ends the last line with a new line", fn() {
        // Act
        let actual_value =
          with_terminal_columns(30, fn() {
            progress.line(
              new(),
              RunFinishedProgress(
                completed: 2,
                total: 2,
                teardown_failed: 0,
                setup_stopped: 0,
              ),
            )
          })

        // Assert
        actual_value
        |> should
        |> match_equal("\r2/2 [█████████████] 100% done \n")
        |> require_match("the last line should end with a new line")
      }),

      it("names the teardown failures on the last line", fn() {
        // Act
        let actual_value =
          with_terminal_columns(60, fn() {
            progress.line(
              new(),
              RunFinishedProgress(
                completed: 2,
                total: 2,
                teardown_failed: 1,
                setup_stopped: 0,
              ),
            )
          })

        // Assert
        actual_value
        |> should
        |> match_equal(
          "\r2/2 [████████████████████████] 100% done, 1 teardown failed \n",
        )
        |> require_match("the last line should count the teardown failures")
      }),
    ]),

    group("terminal width", [
      it("gets the line width from the terminal", fn() {
        // Act
        let actual_value =
          with_terminal_columns(50, run_started_line)
          |> line_width

        // Assert
        actual_value
        |> should
        |> match_equal(50)
        |> require_match("the line should be as wide as the terminal")
      }),

      it("gets the line width from COLUMNS without a terminal", fn() {
        // All the COLUMNS cases are in one test, because the environment
        // belongs to the whole node and tests run at the same time.

        // Act
        let actual_value =
          without_terminal(fn() {
            [Some("60"), Some("60 wide"), Some("0"), Some("wide"), None]
            |> map(fn(value) {
              with_columns_variable(value, run_started_line)
              |> line_width
            })
          })

        // Assert
        actual_value
        |> should
        |> match_equal([60, 60, 80, 80, 80])
        |> require_match("COLUMNS should set the width, with 80 as the default")
      }),
    ]),
  ])
}

@external(erlang, "dream_test_reporter_test_ffi", "with_terminal_columns")
fn with_terminal_columns(columns: Int, function: fn() -> a) -> a

@external(erlang, "dream_test_reporter_test_ffi", "without_terminal")
fn without_terminal(function: fn() -> a) -> a

@external(erlang, "dream_test_reporter_test_ffi", "with_columns_variable")
fn with_columns_variable(value: Option(String), function: fn() -> a) -> a

fn passed(groups: List(String), name: String) -> TestResult {
  TestResult(
    name: name,
    groups: groups,
    status: Passed,
    duration_ms: 0,
    tags: [],
    failures: [],
    kind: Unit,
  )
}

fn run_started_line() -> String {
  progress.line(new(), RunStartedProgress(total: 4))
}

/// The width of a line without its carriage return.
fn line_width(line: String) -> Int {
  length(line) - 1
}
