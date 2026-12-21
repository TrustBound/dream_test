//// The tests of the outputs that the guide on matchers shows.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/types.{BddFailuresOnly}
import dream_test/runner.{new, run, silent}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import snippets/guides/assertions_failure_reasons
import snippets/guides/assertions_failures.{failing_tests}
import snippets_outputs.{bdd_report, expected, render_with_bdd}

pub fn tests() -> TestSuite {
  describe("Guide: matchers", [
    it("the failures report shows each kind of failure", fn() {
      // Act
      let report =
        new([failing_tests()])
        |> silent()
        |> run()
        |> render_with_bdd(BddFailuresOnly)

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_assertions_failures"))
      |> require_match("expected test/outputs/guide_assertions_failures.txt")
    }),
    it("the failure reasons check passes", fn() {
      // Act
      let report = bdd_report([assertions_failure_reasons.tests()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_assertions_reasons"))
      |> require_match("expected test/outputs/guide_assertions_reasons.txt")
    }),
  ])
}
