import dream_test/matchers.{succeed}
import dream_test/runner.{add_suites, new, run}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}

pub fn unit_suite() -> TestSuite {
  describe("Unit", [
    it("adds", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn integration_suite() -> TestSuite {
  describe("Integration", [
    it("connects", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn run_unit_and_integration_suites() -> RunReport {
  new([])
  |> add_suites([unit_suite()])
  |> add_suites([integration_suite()])
  |> run()
}
