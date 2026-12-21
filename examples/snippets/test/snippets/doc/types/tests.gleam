import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{new, run, silent}
import dream_test/types.{
  AfterAllHook, AssertionOk, MatchOk, Passed, ReporterCrash, SetupFailed,
  TeardownFailed, Tree, get_tests,
}
import dream_test/unit.{describe, it}
import gleam/list.{length, map}
import snippets/doc/types/allow_no_tests.{allowed_empty_run_passes}
import snippets/doc/types/assertion_result.{two_plus_three_is_five}
import snippets/doc/types/call.{with_input_gets_the_input}
import snippets/doc/types/callback.{no_input_ignores_the_input}
import snippets/doc/types/failed.{teardown_failure_fails_the_run}
import snippets/doc/types/failed_with_no_tests.{empty_run_failed_with_no_tests}
import snippets/doc/types/full_name.{groups_then_test_name}
import snippets/doc/types/hook_failure.{drop_schema_failure}
import snippets/doc/types/is_failure.{setup_failed_is_a_failure}
import snippets/doc/types/match_result.{some_holds_forty_two}
import snippets/doc/types/module.{be_even}
import snippets/doc/types/report_hook_failures.{empty_run_has_no_hook_failures}
import snippets/doc/types/report_reporter_crashes.{
  empty_run_has_no_crashed_reporters,
}
import snippets/doc/types/report_tests.{empty_run_has_no_tests}
import snippets/doc/types/reporter_crash.{second_reporter_crash}
import snippets/doc/types/run_report.{empty_run_fails}
import snippets/doc/types/setup_hook_name.{before_all_suites_builder_name}
import snippets/doc/types/status.{handles_failures}
import snippets/doc/types/status_from_failures.{no_failures_means_passed}
import snippets/doc/types/teardown_hook_name.{after_each_suite_builder_name}
import snippets/doc/types/test_result
import snippets/doc/types/to_assertion_result.{match_ok_becomes_assertion_ok}
import snippets/doc/types/tree.{math_tree}
import snippets/doc/types/tree_function.{empty_math_tree}

pub fn tests() {
  describe("Doc examples: types", [
    it("empty_math_tree has the name, the context and no tags", fn() {
      // Act
      let math = empty_math_tree()

      // Assert
      math
      |> should
      |> match_equal(Tree(initial: 0, name: "math", tags: [], tests: []))
      |> require_match("expected a tree named math with context 0")
    }),
    it("be_even keeps an even number", fn() {
      // Act
      let result = be_even(MatchOk(4))

      // Assert
      result
      |> should
      |> match_equal(MatchOk(4))
      |> require_match("expected be_even to keep 4")
    }),
    it("handles_failures marks both tests SetupFailed", fn() {
      // Act
      let statuses =
        new([handles_failures()])
        |> silent()
        |> run()
        |> get_tests
        |> map(fn(test_result) { test_result.status })

      // Assert
      statuses
      |> should
      |> match_equal([SetupFailed, SetupFailed])
      |> require_match("expected both tests to be SetupFailed")
    }),
    it("read_the_test_results gives one passed test", fn() {
      // Act
      let results = test_result.read_the_test_results()

      // Assert
      results
      |> map(fn(result) { #(result.name, result.status) })
      |> should
      |> match_equal([#("passes", Passed)])
      |> require_match("expected one passed test")
    }),
    it("math_tree holds one test in the math group", fn() {
      // Act
      let math = math_tree()

      // Assert
      #(math.name, length(math.tests))
      |> should
      |> match_equal(#("math", 1))
      |> require_match("expected the math group with one test")
    }),
    it("two_plus_three_is_five passes", fn() {
      // Act
      let result = two_plus_three_is_five()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected two_plus_three_is_five to pass")
    }),
    it("some_holds_forty_two passes", fn() {
      // Act
      let result = some_holds_forty_two()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected some_holds_forty_two to pass")
    }),
    it("match_ok_becomes_assertion_ok passes", fn() {
      // Act
      let result = match_ok_becomes_assertion_ok()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected match_ok_becomes_assertion_ok to pass")
    }),
    it("no_input_ignores_the_input passes", fn() {
      // Act
      let result = no_input_ignores_the_input()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected no_input_ignores_the_input to pass")
    }),
    it("with_input_gets_the_input passes", fn() {
      // Act
      let result = with_input_gets_the_input()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected with_input_gets_the_input to pass")
    }),
    it("groups_then_test_name passes", fn() {
      // Act
      let result = groups_then_test_name()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected groups_then_test_name to pass")
    }),
    it("no_failures_means_passed passes", fn() {
      // Act
      let result = no_failures_means_passed()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected no_failures_means_passed to pass")
    }),
    it("setup_failed_is_a_failure passes", fn() {
      // Act
      let result = setup_failed_is_a_failure()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected setup_failed_is_a_failure to pass")
    }),
    it("after_each_suite_builder_name passes", fn() {
      // Act
      let result = after_each_suite_builder_name()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected after_each_suite_builder_name to pass")
    }),
    it("before_all_suites_builder_name passes", fn() {
      // Act
      let result = before_all_suites_builder_name()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected before_all_suites_builder_name to pass")
    }),
    it("drop_schema_failure gives the expected value", fn() {
      // Act
      let result = drop_schema_failure()

      // Assert
      result
      |> should
      |> match_equal(TeardownFailed(
        hook: AfterAllHook,
        path: ["Database"],
        message: "could not drop the test schema",
      ))
      |> require_match(
        "expected drop_schema_failure to give the expected value",
      )
    }),
    it("second_reporter_crash gives the expected value", fn() {
      // Act
      let result = second_reporter_crash()

      // Assert
      result
      |> should
      |> match_equal(ReporterCrash(position: 2, reason: "error:badarith"))
      |> require_match(
        "expected second_reporter_crash to give the expected value",
      )
    }),
    it("empty_run_fails passes", fn() {
      // Act
      let result = empty_run_fails()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected empty_run_fails to pass")
    }),
    it("allowed_empty_run_passes passes", fn() {
      // Act
      let result = allowed_empty_run_passes()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected allowed_empty_run_passes to pass")
    }),
    it("empty_run_failed_with_no_tests passes", fn() {
      // Act
      let result = empty_run_failed_with_no_tests()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected empty_run_failed_with_no_tests to pass")
    }),
    it("empty_run_has_no_tests passes", fn() {
      // Act
      let result = empty_run_has_no_tests()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected empty_run_has_no_tests to pass")
    }),
    it("empty_run_has_no_hook_failures passes", fn() {
      // Act
      let result = empty_run_has_no_hook_failures()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected empty_run_has_no_hook_failures to pass")
    }),
    it("empty_run_has_no_crashed_reporters passes", fn() {
      // Act
      let result = empty_run_has_no_crashed_reporters()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected empty_run_has_no_crashed_reporters to pass")
    }),
    it("teardown_failure_fails_the_run passes", fn() {
      // Act
      let result = teardown_failure_fails_the_run()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected teardown_failure_fails_the_run to pass")
    }),
  ])
}
