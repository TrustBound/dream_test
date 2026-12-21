import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/runner.{new, run, silent}
import dream_test/types.{
  type RunReport, AfterAllHook, Failed, Passed, Pending, SetupFailed, Skipped,
  TeardownFailed, TimedOut, get_hook_failures, get_tests,
}
import dream_test/unit.{after_all, before_all, describe, it}
import gleam/list.{any, count, length}

pub fn tests() {
  describe("Hook failures", [
    it("a failed after_all hook is in the teardown list", fn() {
      // Arrange
      let report =
        new([database_suite()])
        |> silent()
        |> run()

      // Act
      let actual_value = #(after_all_failed(report), length(get_tests(report)))

      // Assert
      actual_value
      |> should
      |> match_equal(#(True, 1))
      |> require_match("expected one test and one after_all failure")
    }),
    it("a failed before_all hook gives SetupFailed", fn() {
      // Arrange
      let report =
        new([broken_database_suite()])
        |> silent()
        |> run()

      // Act
      let actual_value = count_broken(report)

      // Assert
      actual_value
      |> should
      |> match_equal(2)
      |> require_match("expected two broken tests")
    }),
  ])
}

fn stop_database() -> Result(Nil, String) {
  Error("the database did not stop")
}

fn database_suite() {
  describe("Database", [
    after_all(stop_database),
    it("reads a row", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

fn after_all_failed(report: RunReport) -> Bool {
  get_hook_failures(report)
  |> any(fn(failure) {
    case failure {
      TeardownFailed(hook: AfterAllHook, ..) -> True
      _ -> False
    }
  })
}

fn start_database() -> Result(Nil, String) {
  Error("the database did not start")
}

fn broken_database_suite() {
  describe("Broken database", [
    before_all(start_database),
    it("reads a row", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
    it("writes a row", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

fn count_broken(report: RunReport) -> Int {
  count(get_tests(report), fn(result) {
    case result.status {
      Failed | SetupFailed | TimedOut -> True
      Passed | Skipped | Pending -> False
    }
  })
}
