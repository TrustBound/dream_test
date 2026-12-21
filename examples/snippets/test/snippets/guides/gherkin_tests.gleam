//// The tests of the outputs that the guide on Gherkin shows.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/gherkin.{format}
import dream_test/runner.{new, run, silent}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import snippets/guides/gherkin_cart_steps.{failing_feature}
import snippets/guides/gherkin_file_failures.{failing_feature_file}
import snippets/guides/gherkin_step_tests
import snippets/readme/gherkin_inline
import snippets_outputs.{bdd_report, expected, without_durations}

pub fn tests() -> TestSuite {
  describe("Guide: Gherkin", [
    it("the inline feature passes", fn() {
      // Act
      let report = gherkin_report([gherkin_inline.tests()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_gherkin_inline"))
      |> require_match("expected test/outputs/guide_gherkin_inline.txt")
    }),
    it("a failing check and an undefined step fail their scenarios", fn() {
      // Act
      let report = gherkin_report([failing_feature()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_gherkin_failures"))
      |> require_match("expected test/outputs/guide_gherkin_failures.txt")
    }),
    it("each failure of a feature file names its step and line", fn() {
      // Act
      let report = gherkin_report([failing_feature_file()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_gherkin_file_failures"))
      |> require_match("expected test/outputs/guide_gherkin_file_failures.txt")
    }),
    it("the step tests pass", fn() {
      // Act
      let report = bdd_report([gherkin_step_tests.tests()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_gherkin_check"))
      |> require_match("expected test/outputs/guide_gherkin_check.txt")
    }),
  ])
}

/// The Gherkin report of a run of `suites`, with every duration set to 0.
fn gherkin_report(suites: List(TestSuite)) -> String {
  new(suites)
  |> silent()
  |> run()
  |> without_durations()
  |> format()
}
