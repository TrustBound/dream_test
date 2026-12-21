import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionOk}
import dream_test/unit.{describe, it}
import snippets/doc/gherkin/types/data_table.{data_table_holds_rows}
import snippets/doc/gherkin/types/doc_string.{doc_string_holds_json}
import snippets/doc/gherkin/types/empty_background.{
  empty_background_has_no_steps,
}
import snippets/doc/gherkin/types/empty_examples.{empty_examples_have_no_rows}
import snippets/doc/gherkin/types/examples.{examples_hold_a_table}
import snippets/doc/gherkin/types/examples_table.{examples_table_holds_rows}
import snippets/doc/gherkin/types/feature.{feature_holds_its_name}
import snippets/doc/gherkin/types/keyword_from_string.{then_text_reads_as_then}
import snippets/doc/gherkin/types/keyword_to_string.{given_reads_as_given}
import snippets/doc/gherkin/types/phase_to_string.{when_phase_reads_as_when}
import snippets/doc/gherkin/types/resolve_phase.{and_after_given_is_a_given_step}
import snippets/doc/gherkin/types/rule.{rule_holds_its_name}
import snippets/doc/gherkin/types/scenario.{scenario_holds_its_name}
import snippets/doc/gherkin/types/scenario_keyword.{
  scenario_outline_reads_as_scenario_outline,
}
import snippets/doc/gherkin/types/scenario_keyword_to_string.{
  example_reads_as_example,
}
import snippets/doc/gherkin/types/step.{step_holds_its_text}

pub fn tests() {
  describe("Doc examples: gherkin/types", [
    it("given_reads_as_given passes", fn() {
      // Act
      let result = given_reads_as_given()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected given_reads_as_given to give the documented result",
      )
    }),
    it("and_after_given_is_a_given_step passes", fn() {
      // Act
      let result = and_after_given_is_a_given_step()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected and_after_given_is_a_given_step to give the documented result",
      )
    }),
    it("doc_string_holds_json passes", fn() {
      // Act
      let result = doc_string_holds_json()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected doc_string_holds_json to give the documented result",
      )
    }),
    it("data_table_holds_rows passes", fn() {
      // Act
      let result = data_table_holds_rows()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected data_table_holds_rows to give the documented result",
      )
    }),
    it("step_holds_its_text passes", fn() {
      // Act
      let result = step_holds_its_text()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected step_holds_its_text to give the documented result",
      )
    }),
    it("empty_background_has_no_steps passes", fn() {
      // Act
      let result = empty_background_has_no_steps()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected empty_background_has_no_steps to give the documented result",
      )
    }),
    it("examples_table_holds_rows passes", fn() {
      // Act
      let result = examples_table_holds_rows()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected examples_table_holds_rows to give the documented result",
      )
    }),
    it("examples_hold_a_table passes", fn() {
      // Act
      let result = examples_hold_a_table()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected examples_hold_a_table to give the documented result",
      )
    }),
    it("scenario_outline_reads_as_scenario_outline passes", fn() {
      // Act
      let result = scenario_outline_reads_as_scenario_outline()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected scenario_outline_reads_as_scenario_outline to give the documented result",
      )
    }),
    it("scenario_holds_its_name passes", fn() {
      // Act
      let result = scenario_holds_its_name()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected scenario_holds_its_name to give the documented result",
      )
    }),
    it("rule_holds_its_name passes", fn() {
      // Act
      let result = rule_holds_its_name()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected rule_holds_its_name to give the documented result",
      )
    }),
    it("feature_holds_its_name passes", fn() {
      // Act
      let result = feature_holds_its_name()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected feature_holds_its_name to give the documented result",
      )
    }),
    it("example_reads_as_example passes", fn() {
      // Act
      let result = example_reads_as_example()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected example_reads_as_example to give the documented result",
      )
    }),
    it("then_text_reads_as_then passes", fn() {
      // Act
      let result = then_text_reads_as_then()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected then_text_reads_as_then to give the documented result",
      )
    }),
    it("when_phase_reads_as_when passes", fn() {
      // Act
      let result = when_phase_reads_as_when()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected when_phase_reads_as_when to give the documented result",
      )
    }),
    it("empty_examples_have_no_rows passes", fn() {
      // Act
      let result = empty_examples_have_no_rows()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match(
        "expected empty_examples_have_no_rows to give the documented result",
      )
    }),
  ])
}
