import dream_test/matchers.{succeed}
import dream_test/reporters/bdd.{set_summary_only}
import dream_test/reporters/types.{Custom} as _
import dream_test/runner.{run, set_exit_on_failure, set_results_reporters}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}

pub fn main() {
  runner.new([cart_tests()])
  |> set_results_reporters([
    bdd.new() |> set_summary_only(),
    Custom(broken_report),
  ])
  |> set_exit_on_failure()
  |> run()
}

/// A report that crashes, as one with a bug does.
fn broken_report(_report: RunReport) -> String {
  panic as "the report template is missing"
}

fn cart_tests() {
  describe("Cart", [
    it("starts empty", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}
