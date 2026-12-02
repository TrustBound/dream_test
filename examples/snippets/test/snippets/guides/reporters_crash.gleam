import dream_test/matchers.{succeed}
import dream_test/reporters/bdd.{summary_only}
import dream_test/reporters/types.{Custom} as _
import dream_test/runner.{exit_on_failure, results_reporters, run}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}

pub fn main() {
  runner.new([cart_tests()])
  |> results_reporters([
    bdd.new() |> summary_only(),
    Custom(broken_report),
  ])
  |> exit_on_failure()
  |> run()
}

/// A report that crashes, as one with a bug does.
fn broken_report(_report: RunReport) -> String {
  panic as "the report template is missing"
}

fn cart_tests() {
  describe("Cart", [
    it("starts empty", fn() { Ok(succeed()) }),
  ])
}
