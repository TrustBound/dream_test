import dream_test/matchers.{succeed}
import dream_test/runner.{new, run}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type TestResult, get_tests}
import dream_test/unit.{describe, it}

pub fn read_the_test_results() -> List(TestResult) {
  new([example_suite()])
  |> run()
  |> get_tests
}

fn example_suite() -> TestSuite {
  describe("Example", [
    it("passes", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}
