import dream_test/gherkin/parser.{parse_error_to_string, parse_string}
import dream_test/gherkin/types.{
  And, Examples, ExamplesTable, Feature, Given, GivenPhase, KeywordScenario,
  KeywordScenarioOutline, Scenario, Step, find_phase,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/option.{None, Some}
import gleam/result.{map, map_error, try}

pub fn tests() {
  describe("Gherkin syntax tree", [
    it("resolve_phase turns And into the phase of the step before it", fn() {
      // Act
      let actual_value = find_phase(keyword: And, previous: Some(GivenPhase))

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(GivenPhase))
      |> require_match("expected And after Given to resolve to GivenPhase")
    }),
    it("Step can be constructed", fn() {
      // Act
      let actual_value =
        Step(
          keyword: Given,
          text: "I have 1 item",
          doc_string: None,
          data_table: None,
          line: None,
        )

      // Assert
      actual_value
      |> should
      |> match_equal(Step(
        keyword: Given,
        text: "I have 1 item",
        doc_string: None,
        data_table: None,
        line: None,
      ))
      |> require_match("expected Step to be constructible")
    }),
    it("Feature can be constructed", fn() {
      // Arrange
      let step =
        Step(
          keyword: Given,
          text: "I have 1 item",
          doc_string: None,
          data_table: None,
          line: None,
        )
      let scenario =
        Scenario(
          keyword: KeywordScenario,
          name: "Example scenario",
          description: None,
          tags: [],
          steps: [step],
          examples: [],
        )

      // Act
      let actual_value =
        Feature(
          name: "Example feature",
          source: None,
          description: None,
          tags: [],
          background: None,
          scenarios: [scenario],
          rules: [],
        )

      // Assert
      actual_value
      |> should
      |> match_equal(
        Feature(
          name: "Example feature",
          source: None,
          description: None,
          tags: [],
          background: None,
          scenarios: [scenario],
          rules: [],
        ),
      )
      |> require_match("expected Feature to be constructible")
    }),
    it("a Scenario Outline is a Scenario with Examples", fn() {
      // Arrange
      let step =
        Step(
          keyword: Given,
          text: "I have <count> items",
          doc_string: None,
          data_table: None,
          line: None,
        )
      let examples =
        Examples(
          name: "",
          description: None,
          tags: [],
          table: Some(ExamplesTable(headers: ["count"], rows: [["1"], ["5"]])),
        )

      // Act
      let actual_value =
        Scenario(
          keyword: KeywordScenarioOutline,
          name: "Example outline",
          description: None,
          tags: [],
          steps: [step],
          examples: [examples],
        )

      // Assert
      actual_value
      |> should
      |> match_equal(
        Scenario(
          keyword: KeywordScenarioOutline,
          name: "Example outline",
          description: None,
          tags: [],
          steps: [step],
          examples: [examples],
        ),
      )
      |> require_match("expected a Scenario with Examples to be constructible")
    }),
    it("parse_string parses a minimal feature", fn() {
      // Arrange
      let content =
        "@smoke\n"
        <> "Feature: Demo\n"
        <> "\n"
        <> "  Scenario: One\n"
        <> "    Given a thing\n"

      // Act
      use feature <- try(
        parse_string(content)
        |> map_error(parse_error_to_string),
      )

      // Assert
      feature.name
      |> should
      |> match_equal("Demo")
      |> require_match("expected feature name Demo")
    }),
    it("a parse error names its line", fn() {
      // Act
      let actual_value =
        parse_string("Feature: Demo\n  Scenario: One\n    And a thing\n")
        |> map(fn(feature) { feature.name })
        |> map_error(parse_error_to_string)

      // Assert
      actual_value
      |> should
      |> match_equal(Error(
        "line 3: \"And a thing\" has no step before it. And, But and * take the phase of the step before them, so the first step of a Background, or of a Scenario with no Background steps, must use Given, When or Then.",
      ))
      |> require_match("expected a parse error on line 3")
    }),
  ])
}
