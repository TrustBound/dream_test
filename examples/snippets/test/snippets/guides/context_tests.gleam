//// The tests of the outputs that the guide on shared contexts shows.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import snippets/guides/context_store
import snippets/guides/context_store_down.{store_down_tests}
import snippets/guides/context_store_setup_tests
import snippets/hooks/context_aware_tests
import snippets_outputs.{bdd_report, expected}

pub fn tests() -> TestSuite {
  describe("Guide: shared contexts", [
    it("the counter suite passes", fn() {
      // Act
      let report = bdd_report([context_aware_tests.tests()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_context_counter"))
      |> require_match("expected test/outputs/guide_context_counter.txt")
    }),
    it("the user store suite passes", fn() {
      // Act
      let report = bdd_report([context_store.tests()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_context_store"))
      |> require_match("expected test/outputs/guide_context_store.txt")
    }),
    it("a failing context setup gives SetupFailed", fn() {
      // Act
      let report = bdd_report([store_down_tests()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_context_store_down"))
      |> require_match("expected test/outputs/guide_context_store_down.txt")
    }),
    it("the setup checks pass", fn() {
      // Act
      let report = bdd_report([context_store_setup_tests.tests()])

      // Assert
      Ok(report)
      |> should
      |> match_equal(expected("guide_context_checks"))
      |> require_match("expected test/outputs/guide_context_checks.txt")
    }),
  ])
}
