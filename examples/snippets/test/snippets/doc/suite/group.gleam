import dream_test/context.{value}
import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/suite.{type TestSuite, group}
import dream_test/unit
import dream_test/unit_context

pub fn all_suites() -> TestSuite {
  group(name: "all", suites: [plain_suite(), number_suite()])
}

fn plain_suite() -> TestSuite {
  unit.describe("Plain", [
    unit.it("passes", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

fn number_suite() -> TestSuite {
  unit_context.describe("Numbers", value(41), [
    unit_context.it("is 41", fn(number: Int) {
      // Act
      let actual_value = number

      // Assert
      actual_value
      |> should
      |> match_equal(41)
      |> require_match("expected 41")
    }),
  ])
}
