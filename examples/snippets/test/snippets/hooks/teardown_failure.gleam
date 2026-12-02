import dream_test/matchers.{be_equal, or_fail_with, should, succeed}
import dream_test/runner.{new, run}
import dream_test/types.{
  AfterAllHook, Passed, TeardownFailed, report_hook_failures, report_tests,
}
import dream_test/unit.{after_all, describe, it}
import gleam/list.{map}

pub fn cleanup_failure_tests() {
  describe("Database", [
    after_all(fn() { Error("could not drop the test schema") }),
    it("saves a user", fn() { Ok(succeed()) }),
  ])
}

pub fn tests() {
  describe("Teardown failure example", [
    it("keeps the status of the test", fn() {
      new([cleanup_failure_tests()])
      |> run()
      |> report_tests
      |> map(fn(result) { result.status })
      |> should
      |> be_equal([Passed])
      |> or_fail_with("expected the test to stay Passed")
    }),
    it("puts the failure in the teardown list of the report", fn() {
      new([cleanup_failure_tests()])
      |> run()
      |> report_hook_failures
      |> should
      |> be_equal([
        TeardownFailed(
          hook: AfterAllHook,
          path: ["Database"],
          message: "could not drop the test schema",
        ),
      ])
      |> or_fail_with("expected one teardown failure")
    }),
  ])
}
