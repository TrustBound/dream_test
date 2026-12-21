import dream_test/matchers.{succeed}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/unit.{describe, group, it, with_tags}

pub fn tests() {
  describe("Tagged tests", [
    // Tag a whole group (all tests inside inherit these tags)
    group("integration", [
      it("slow path", fn() {
        // Act
        let outcome = succeed()

        // Assert
        Ok(outcome)
      }),
      it("another slow path", fn() {
        // Act
        let outcome = succeed()

        // Assert
        Ok(outcome)
      }),
    ])
      |> with_tags(["integration", "slow"]),

    // Or tag a single test
    it("smoke", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    })
      |> with_tags(["smoke"]),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}
