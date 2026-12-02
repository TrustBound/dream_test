import dream_test/matchers.{succeed}
import dream_test/reporters/json.{report_pretty}
import dream_test/runner.{new, run}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}
import gleam/io.{print}

pub fn example_suite() -> TestSuite {
  describe("Example Suite", [
    it("passes", fn() { Ok(succeed()) }),
  ])
}

pub fn main() -> RunReport {
  let report = new([example_suite()]) |> run()
  report |> report_pretty(print)
}
