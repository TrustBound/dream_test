import dream_test/matchers.{succeed}
import dream_test/reporters/bdd
import dream_test/runner.{
  type TestInfo, allow_no_tests, exit_on_failure, filter_tests,
  results_reporters, run,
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
      it("starts empty", fn() { Ok(succeed()) }),
    ]),
  ])
  |> filter_tests(only_migrations)
  |> results_reporters([bdd.new()])
  |> allow_no_tests()
  |> exit_on_failure()
  |> run()
}
