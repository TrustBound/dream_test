import dream_test/matchers.{succeed}
import dream_test/reporters/progress
import dream_test/runner.{run, set_exit_on_failure, set_progress_reporter}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("Progress reporter", [
    it("passes", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
    it("also passes", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_exit_on_failure()
  |> run()
}
