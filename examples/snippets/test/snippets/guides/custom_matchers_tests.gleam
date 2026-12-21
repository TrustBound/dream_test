//// The tests of the outputs that the guide on custom matchers shows.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import snippets/guides/custom_matchers_matcher_tests
import snippets/guides/custom_matchers_usage.{failing_tests}
import snippets_outputs.{bdd_report, expected}

pub fn tests() -> TestSuite {
  describe("Guide: custom matchers", [
    it("the failure report shows the custom failure", fn() {
      // Act
      let report = bdd_report([failing_tests()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_custom_matchers_failure"))
      |> require_match(
        "expected test/outputs/guide_custom_matchers_failure.txt",
      )
    }),
    it("the matcher tests pass", fn() {
      // Act
      let report = bdd_report([custom_matchers_matcher_tests.tests()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_custom_matchers_checks"))
      |> require_match("expected test/outputs/guide_custom_matchers_checks.txt")
    }),
  ])
}
