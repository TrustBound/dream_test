import dream_test/matchers.{succeed}
import dream_test/reporters/bdd
import dream_test/runner.{
  type TestInfo, run, set_allow_no_tests, set_exit_on_failure,
  set_results_reporters, set_test_filter,
}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}
import gleam/list.{contains}

pub fn only_migrations(info: TestInfo) -> Bool {
  contains(info.tags, "migration")
}

pub fn main() -> RunReport {
  runner.new([
    describe("Cart", [
      it("starts empty", fn() {
        // Act
        let outcome = succeed()

        // Assert
        Ok(outcome)
      }),
    ]),
  ])
  |> set_test_filter(only_migrations)
  |> set_results_reporters([bdd.new()])
  |> set_allow_no_tests()
  |> set_exit_on_failure()
  |> run()
}
