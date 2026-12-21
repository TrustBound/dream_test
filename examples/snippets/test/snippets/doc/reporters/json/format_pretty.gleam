import dream_test/matchers.{succeed}
import dream_test/reporters/json.{format_pretty}
import dream_test/runner.{new, run}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}

pub fn example_suite() -> TestSuite {
  describe("Example Suite", [
    it("passes", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn main() -> String {
  let report = new([example_suite()]) |> run()
  format_pretty(report)
}
