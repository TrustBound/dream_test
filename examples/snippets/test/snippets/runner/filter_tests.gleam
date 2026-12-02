import dream_test/matchers.{be_equal, or_fail_with, should, succeed}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  type TestInfo, exit_on_failure, filter_tests, progress_reporter,
  results_reporters, run,
}
import dream_test/unit.{describe, it, with_tags}
import gleam/list.{contains}

pub fn tests() {
  describe("Filtering tests", [
    it("smoke", fn() {
      1 + 1
      |> should
      |> be_equal(2)
      |> or_fail_with("math should work")
    })
      |> with_tags(["smoke"]),
    it("slow", fn() { Ok(succeed()) })
      |> with_tags(["slow"]),
  ])
}

pub fn only_smoke(info: TestInfo) -> Bool {
  contains(info.tags, "smoke")
}

pub fn main() {
  runner.new([tests()])
  |> filter_tests(only_smoke)
  |> progress_reporter(progress.new())
  |> results_reporters([bdd.new()])
  |> exit_on_failure()
  |> run()
}
