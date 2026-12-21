import dream_test/gherkin/types.{
  type PhaseError, type StepKeyword, type StepPhase, And, Asterisk, Background,
  But, ExamplesTable, Given, GivenPhase, KeywordExample, KeywordScenario,
  KeywordScenarioOutline, KeywordScenarioTemplate, MissingPhase, Step, Then,
  ThenPhase, When, WhenPhase, empty_background, empty_examples, find_phase,
  keyword_to_string, parse_keyword, phase_to_string, scenario_keyword_to_string,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionOk} as _
import dream_test/unit.{describe, it}
import gleam/list.{map}
import gleam/option.{None, Some}

pub fn tests() {
  describe("dream_test/gherkin/types", [
    it("keyword_to_string / keyword_from_string work", fn() {
      // Act
      let actual_value =
        Given
        |> keyword_to_string()

      // Assert
      actual_value
      |> should
      |> match_equal("Given")
      |> require_match("keyword_to_string(Given) should be Given")
    }),

    it("scenario_keyword_to_string gives the text of every keyword", fn() {
      // Act
      let actual_value =
        [
          KeywordScenario,
          KeywordExample,
          KeywordScenarioOutline,
          KeywordScenarioTemplate,
        ]
        |> map(scenario_keyword_to_string)

      // Assert
      actual_value
      |> should
      |> match_equal([
        "Scenario",
        "Example",
        "Scenario Outline",
        "Scenario Template",
      ])
      |> require_match("expected the keyword texts")
    }),

    it("keyword_from_string returns None for unknown keywords", fn() {
      // Act
      let actual_value = parse_keyword("Nope")

      // Assert
      actual_value
      |> should
      |> match_equal(None)
      |> require_match("keyword_from_string(unknown) should be None")
    }),

    it("empty_examples produces an empty table", fn() {
      // Act
      let actual_value = empty_examples()

      // Assert
      actual_value
      |> should
      |> match_equal(ExamplesTable(headers: [], rows: []))
      |> require_match("empty_examples should be empty")
    }),

    it("empty_background produces an empty background", fn() {
      // Act
      let actual_value = empty_background()

      // Assert
      actual_value
      |> should
      |> match_equal(Background(name: "", description: None, steps: []))
      |> require_match("empty_background should be empty")
    }),

    it("Step constructor with labeled args can be created", fn() {
      // Act
      let _ =
        Step(
          keyword: Given,
          text: "a step",
          doc_string: None,
          data_table: None,
          line: None,
        )

      // Assert
      Ok(AssertionOk)
    }),

    it("keyword_to_string names every keyword", fn() {
      // Act
      let actual_value =
        [
          Given,
          When,
          Then,
          And,
          But,
          Asterisk,
        ]
        |> map(keyword_to_string)

      // Assert
      actual_value
      |> should
      |> match_equal(["Given", "When", "Then", "And", "But", "*"])
      |> require_match("each keyword should have its name")
    }),

    it("keyword_from_string reads every keyword", fn() {
      // Act
      let actual_value =
        ["Given", "When", "Then", "And", "But", "*"]
        |> map(parse_keyword)

      // Assert
      actual_value
      |> should
      |> match_equal([
        Some(Given),
        Some(When),
        Some(Then),
        Some(And),
        Some(But),
        Some(Asterisk),
      ])
      |> require_match("each name should give its keyword")
    }),

    it("resolve_phase gives Given, When and Then their own phase", fn() {
      // Act
      let actual_value =
        [Given, When, Then]
        |> map(resolve_phase_after_then)

      // Assert
      actual_value
      |> should
      |> match_equal([
        Ok(GivenPhase),
        Ok(WhenPhase),
        Ok(ThenPhase),
      ])
      |> require_match("each primary keyword should give its own phase")
    }),

    it("resolve_phase gives And, But and * the previous phase", fn() {
      // Act
      let actual_value =
        [And, But, Asterisk]
        |> map(resolve_phase_after_then)

      // Assert
      actual_value
      |> should
      |> match_equal([
        Ok(ThenPhase),
        Ok(ThenPhase),
        Ok(ThenPhase),
      ])
      |> require_match("each conjunction should take the previous phase")
    }),

    it(
      "resolve_phase gives Given, When and Then a phase with no previous",
      fn() {
        // Act
        let actual_value =
          [Given, When, Then]
          |> map(resolve_phase_first)

        // Assert
        actual_value
        |> should
        |> match_equal([
          Ok(GivenPhase),
          Ok(WhenPhase),
          Ok(ThenPhase),
        ])
        |> require_match("a primary keyword needs no previous phase")
      },
    ),

    it("resolve_phase gives And, But and * no phase with no previous", fn() {
      // Act
      let actual_value =
        [And, But, Asterisk]
        |> map(resolve_phase_first)

      // Assert
      actual_value
      |> should
      |> match_equal([
        Error(MissingPhase(And)),
        Error(MissingPhase(But)),
        Error(MissingPhase(Asterisk)),
      ])
      |> require_match("a conjunction with no previous step has no phase")
    }),

    it("phase_to_string names every phase", fn() {
      // Act
      let actual_value =
        [GivenPhase, WhenPhase, ThenPhase]
        |> map(phase_to_string)

      // Assert
      actual_value
      |> should
      |> match_equal(["Given", "When", "Then"])
      |> require_match("each phase should have the name of its keyword")
    }),
  ])
}

fn resolve_phase_after_then(
  keyword: StepKeyword,
) -> Result(StepPhase, PhaseError) {
  find_phase(keyword, Some(ThenPhase))
}

fn resolve_phase_first(keyword: StepKeyword) -> Result(StepPhase, PhaseError) {
  find_phase(keyword, None)
}
