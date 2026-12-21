import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  type TestInfo, run, set_exit_on_failure, set_progress_reporter,
  set_results_reporters, set_test_filter,
}
import dream_test/unit.{describe, it, with_tags}
import gleam/list.{contains}

pub fn tests() {
  describe("Filtering tests", [
    it("smoke", fn() {
      // Act
      let actual_value = 1 + 1

      // Assert
      actual_value
      |> should
      |> match_equal(2)
      |> require_match("math should work")
    })
      |> with_tags(["smoke"]),
    it("slow", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    })
      |> with_tags(["slow"]),
  ])
}

pub fn only_smoke(info: TestInfo) -> Bool {
  contains(info.tags, "smoke")
}

pub fn main() {
  runner.new([tests()])
  |> set_test_filter(only_smoke)
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}
