import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/reporters/bdd.{set_failures_only}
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
      it("counts two items", fn() {
        // Act
        let actual_value = 1

        // Assert
        actual_value
        |> should
        |> match_equal(2)
        |> require_match("expected two items")
      }),
    ]),
  ])
  |> set_results_reporters([bdd.new() |> set_failures_only()])
  |> run()
}
