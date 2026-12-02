import dream_test/matchers.{be_equal, or_fail_with, should, succeed}
import dream_test/runner.{new, run, silent}
import dream_test/types.{
  type RunReport, AfterAllHook, Failed, Passed, Pending, SetupFailed, Skipped,
  TeardownFailed, TimedOut, report_hook_failures, report_tests,
}
import dream_test/unit.{after_all, before_all, describe, it}
import gleam/list.{any, count, length}

fn stop_database() -> Result(Nil, String) {
  Error("the database did not stop")
}

fn database_suite() {
  describe("Database", [
    after_all(stop_database),
    it("reads a row", fn() { Ok(succeed()) }),
  ])
}

fn after_all_failed(report: RunReport) -> Bool {
  report_hook_failures(report)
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
    it("reads a row", fn() { Ok(succeed()) }),
    it("writes a row", fn() { Ok(succeed()) }),
  ])
}

fn count_broken(report: RunReport) -> Int {
  count(report_tests(report), fn(result) {
    case result.status {
      Failed | SetupFailed | TimedOut -> True
      Passed | Skipped | Pending -> False
    }
  })
}

pub fn tests() {
  describe("Hook failures", [
    it("a failed after_all hook is in the teardown list", fn() {
      let report =
        new([database_suite()])
        |> silent()
        |> run()

      #(after_all_failed(report), length(report_tests(report)))
      |> should
      |> be_equal(#(True, 1))
      |> or_fail_with("expected one test and one after_all failure")
    }),
    it("a failed before_all hook gives SetupFailed", fn() {
      let report =
        new([broken_database_suite()])
        |> silent()
        |> run()

      count_broken(report)
      |> should
      |> be_equal(2)
      |> or_fail_with("expected two broken tests")
    }),
  ])
}
