import dream_test/matchers.{succeed}
import dream_test/reporters/bdd.{summary_only}
import dream_test/runner.{results_reporters, run}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}

pub fn main() -> RunReport {
  runner.new([
    describe("Cart", [
      it("starts empty", fn() { Ok(succeed()) }),
      it("adds an item", fn() { Ok(succeed()) }),
    ]),
  ])
  |> results_reporters([bdd.new() |> summary_only()])
  |> run()
}
