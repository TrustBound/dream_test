import dream_test/matchers.{succeed}
import dream_test/reporters/gherkin as gherkin_reporter
import dream_test/runner.{new, run}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}
import gleam/io.{print}

pub fn tests() -> TestSuite {
  describe("Shopping Cart", [
    it("adds items", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn main() -> RunReport {
  let report = new([tests()]) |> run()
  gherkin_reporter.report(report, print)
}
