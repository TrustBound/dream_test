import dream_test/context.{value}
import dream_test/gherkin/feature.{feature, given, scenario, then}
import dream_test/gherkin/steps.{type StepContext}
import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/runner.{new, run}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type AssertionResult, type RunReport}
import dream_test/unit
import dream_test/unit_context

pub fn run_all_suites() -> RunReport {
  new([plain_suite(), number_suite(), word_feature()])
  |> run()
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

fn set_word(_word: String, _context: StepContext) -> Result(String, String) {
  Ok("hello")
}

fn check_word(
  word: String,
  _context: StepContext,
) -> Result(AssertionResult, String) {
  word
  |> should
  |> match_equal("hello")
  |> require_match("expected hello")
}

fn word_feature() -> TestSuite {
  let steps =
    steps.new(initial: "")
    |> steps.given("the word hello", set_word)
    |> steps.then("the word is hello", check_word)

  feature("Words", steps, [
    scenario("Keeping a word", [
      given("the word hello"),
      then("the word is hello"),
    ]),
  ])
}
