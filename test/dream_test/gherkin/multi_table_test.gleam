//// Test that multiple steps with tables work correctly

import dream_test/gherkin/parser.{parse_error_to_string, parse_string}
import dream_test/gherkin/types.{
  type Feature, type Scenario, type Step, DataTable,
} as _
import dream_test/matchers.{build_failure}
import dream_test/types.{AssertionOk}
import dream_test/unit.{describe, it}
import gleam/option.{None, Some}
import gleam/result.{map_error, try}

pub fn tests() {
  describe("Multiple tables in steps", [
    it("parser correctly parses multiple tables", fn() {
      // Arrange
      let content =
        "Feature: Multi Table\n"
        <> "\n"
        <> "  Scenario: Two tables\n"
        <> "    Given the first table:\n"
        <> "      | A | B |\n"
        <> "      | 1 | 2 |\n"
        <> "    When the second table:\n"
        <> "      | X | Y |\n"
        <> "      | 3 | 4 |\n"

      // Act
      let validation_result = {
        use feature <- try(parse_content(content))
        use scenario <- try(get_single_scenario(feature))
        use #(step1, step2) <- try(get_two_steps(scenario))
        use table1 <- try(get_step_table(step1, "Step 1"))
        use table2 <- try(get_step_table(step2, "Step 2"))
        use _ <- try(verify_table(table1, expected_table1(), "First"))
        use _ <- try(verify_table(table2, expected_table2(), "Second"))
        Ok(Nil)
      }

      // Assert
      case validation_result {
        Ok(_) -> Ok(AssertionOk)
        Error(message) -> Ok(build_failure(message))
      }
    }),
  ])
}

fn parse_content(content: String) -> Result(Feature, String) {
  parse_string(content)
  |> map_error(parse_error_to_string)
}

fn get_single_scenario(feature: Feature) -> Result(Scenario, String) {
  case feature.scenarios {
    [scenario] -> Ok(scenario)
    _ -> Error("Expected 1 scenario")
  }
}

fn get_two_steps(scenario: Scenario) -> Result(#(Step, Step), String) {
  extract_two_steps(scenario.steps)
}

fn extract_two_steps(steps: List(Step)) -> Result(#(Step, Step), String) {
  case steps {
    [step1, step2] -> Ok(#(step1, step2))
    _ -> Error("Expected 2 steps")
  }
}

fn get_step_table(
  step: Step,
  step_name: String,
) -> Result(List(List(String)), String) {
  case step.data_table {
    Some(DataTable(rows)) -> Ok(rows)
    None -> Error(step_name <> " has no table")
  }
}

fn verify_table(
  actual: List(List(String)),
  expected: List(List(String)),
  table_name: String,
) -> Result(Nil, String) {
  case actual == expected {
    True -> Ok(Nil)
    False -> Error(table_name <> " table has wrong content")
  }
}

fn expected_table1() -> List(List(String)) {
  [["A", "B"], ["1", "2"]]
}

fn expected_table2() -> List(List(String)) {
  [["X", "Y"], ["3", "4"]]
}
