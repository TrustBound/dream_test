import dream_test/matchers.{be_equal, or_fail_with, should, succeed}
import dream_test/reporters/bdd.{failures_only}
import dream_test/runner.{results_reporters, run}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}

pub fn main() -> RunReport {
  runner.new([
    describe("Cart", [
      it("starts empty", fn() { Ok(succeed()) }),
      it("counts two items", fn() {
        1
        |> should
        |> be_equal(2)
        |> or_fail_with("expected two items")
      }),
    ]),
  ])
  |> results_reporters([bdd.new() |> failures_only()])
  |> run()
}
