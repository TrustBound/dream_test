import dream_test/matchers.{succeed}
import dream_test/reporters/bdd.{set_summary_only}
import dream_test/runner.{run, set_results_reporters}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}

pub fn main() -> RunReport {
  runner.new([
    describe("Cart", [
      it("starts empty", fn() {
        // Act
        let outcome = succeed()

        // Assert
        Ok(outcome)
      }),
      it("adds an item", fn() {
        // Act
        let outcome = succeed()

        // Assert
        Ok(outcome)
      }),
    ]),
  ])
  |> set_results_reporters([bdd.new() |> set_summary_only()])
  |> run()
}
