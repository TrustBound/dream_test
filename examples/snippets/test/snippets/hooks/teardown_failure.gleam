import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/runner.{new, run}
import dream_test/types.{
  AfterAllHook, Passed, TeardownFailed, get_hook_failures, get_tests,
}
import dream_test/unit.{after_all, describe, it}
import gleam/list.{map}

pub fn cleanup_failure_tests() {
  describe("Database", [
    after_all(fn() { Error("could not drop the test schema") }),
    it("saves a user", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn tests() {
  describe("Teardown failure example", [
    it("keeps the status of the test", fn() {
      // Act
      let actual_value =
        new([cleanup_failure_tests()])
        |> run()
        |> get_tests
        |> map(fn(result) { result.status })

      // Assert
      actual_value
      |> should
      |> match_equal([Passed])
      |> require_match("expected the test to stay Passed")
    }),
    it("puts the failure in the teardown list of the report", fn() {
      // Act
      let actual_value =
        new([cleanup_failure_tests()])
        |> run()
        |> get_hook_failures

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(
          hook: AfterAllHook,
          path: ["Database"],
          message: "could not drop the test schema",
        ),
      ])
      |> require_match("expected one teardown failure")
    }),
  ])
}
