import dream_test/gherkin/types.{
  type StepKeyword, type StepPhase, And, Asterisk, Background, But,
  ExamplesTable, Given, GivenPhase, KeywordExample, KeywordScenario,
  KeywordScenarioOutline, KeywordScenarioTemplate, Step, Then, ThenPhase, When,
  WhenPhase, empty_background, empty_examples, keyword_from_string,
  keyword_to_string, phase_to_string, resolve_phase, scenario_keyword_to_string,
}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/types.{AssertionOk} as _
import dream_test/unit.{describe, it}
import gleam/list.{map}
import gleam/option.{None, Some}

pub fn tests() {
  describe("dream_test/gherkin/types", [
    it("keyword_to_string / keyword_from_string work", fn() {
      Given
      |> keyword_to_string()
      |> should
      |> be_equal("Given")
      |> or_fail_with("keyword_to_string(Given) should be Given")
    }),

    it("scenario_keyword_to_string gives the text of every keyword", fn() {
      [
        KeywordScenario,
        KeywordExample,
        KeywordScenarioOutline,
        KeywordScenarioTemplate,
      ]
      |> map(scenario_keyword_to_string)
      |> should
      |> be_equal([
        "Scenario",
        "Example",
        "Scenario Outline",
        "Scenario Template",
      ])
      |> or_fail_with("expected the keyword texts")
    }),

    it("keyword_from_string returns None for unknown keywords", fn() {
      keyword_from_string("Nope")
      |> should
      |> be_equal(None)
      |> or_fail_with("keyword_from_string(unknown) should be None")
    }),

    it("empty_examples produces an empty table", fn() {
      empty_examples()
      |> should
      |> be_equal(ExamplesTable(headers: [], rows: []))
      |> or_fail_with("empty_examples should be empty")
    }),

    it("empty_background produces an empty background", fn() {
      empty_background()
      |> should
      |> be_equal(Background(name: "", description: None, steps: []))
      |> or_fail_with("empty_background should be empty")
    }),

    it("Step constructor with labeled args can be created", fn() {
      let _ =
        Step(
          keyword: Given,
          text: "a step",
          doc_string: None,
          data_table: None,
          line: None,
        )
      Ok(AssertionOk)
    }),

    it("keyword_to_string names every keyword", fn() {
      [
        Given,
        When,
        Then,
        And,
        But,
        Asterisk,
      ]
      |> map(keyword_to_string)
      |> should
      |> be_equal(["Given", "When", "Then", "And", "But", "*"])
      |> or_fail_with("each keyword should have its name")
    }),

    it("keyword_from_string reads every keyword", fn() {
      ["Given", "When", "Then", "And", "But", "*"]
      |> map(keyword_from_string)
      |> should
      |> be_equal([
        Some(Given),
        Some(When),
        Some(Then),
        Some(And),
        Some(But),
        Some(Asterisk),
      ])
      |> or_fail_with("each name should give its keyword")
    }),

    it("resolve_phase gives Given, When and Then their own phase", fn() {
      [Given, When, Then]
      |> map(resolve_phase_after_then)
      |> should
      |> be_equal([
        Ok(GivenPhase),
        Ok(WhenPhase),
        Ok(ThenPhase),
      ])
      |> or_fail_with("each primary keyword should give its own phase")
    }),

    it("resolve_phase gives And, But and * the previous phase", fn() {
      [And, But, Asterisk]
      |> map(resolve_phase_after_then)
      |> should
      |> be_equal([
        Ok(ThenPhase),
        Ok(ThenPhase),
        Ok(ThenPhase),
      ])
      |> or_fail_with("each conjunction should take the previous phase")
    }),

    it(
      "resolve_phase gives Given, When and Then a phase with no previous",
      fn() {
        [Given, When, Then]
        |> map(resolve_phase_first)
        |> should
        |> be_equal([
          Ok(GivenPhase),
          Ok(WhenPhase),
          Ok(ThenPhase),
        ])
        |> or_fail_with("a primary keyword needs no previous phase")
      },
    ),

    it("resolve_phase gives And, But and * no phase with no previous", fn() {
      [And, But, Asterisk]
      |> map(resolve_phase_first)
      |> should
      |> be_equal([Error(Nil), Error(Nil), Error(Nil)])
      |> or_fail_with("a conjunction with no previous step has no phase")
    }),

    it("phase_to_string names every phase", fn() {
      [GivenPhase, WhenPhase, ThenPhase]
      |> map(phase_to_string)
      |> should
      |> be_equal(["Given", "When", "Then"])
      |> or_fail_with("each phase should have the name of its keyword")
    }),
  ])
}

fn resolve_phase_after_then(keyword: StepKeyword) -> Result(StepPhase, Nil) {
  resolve_phase(keyword, Some(ThenPhase))
}

fn resolve_phase_first(keyword: StepKeyword) -> Result(StepPhase, Nil) {
  resolve_phase(keyword, None)
}
