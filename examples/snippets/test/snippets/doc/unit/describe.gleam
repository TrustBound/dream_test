import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}
import gleam/string.{contains, trim}

pub fn tests() -> TestSuite {
  describe("String utilities", [
    it("trims whitespace", fn() {
      // Act
      let actual_value =
        "  hello  "
        |> trim()

      // Assert
      actual_value
      |> should
      |> match_equal("hello")
      |> require_match("Should remove surrounding whitespace")
    }),
    it("finds substrings", fn() {
      // Act
      let actual_value =
        "hello world"
        |> contains("world")

      // Assert
      actual_value
      |> should
      |> match_equal(True)
      |> require_match("Should find 'world' in string")
    }),
  ])
}

pub fn main() -> RunReport {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}
