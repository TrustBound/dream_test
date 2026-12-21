import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd.{
  FormatIncrementalResult, format_incremental_with_test_indent,
}
import dream_test/types.{
  type AssertionResult, type TestResult, Passed, TestResult, Unit,
}

pub fn passing_result() -> TestResult {
  TestResult(
    name: "passes",
    groups: ["Example Suite"],
    status: Passed,
    duration_ms: 0,
    tags: [],
    failures: [],
    kind: Unit,
  )
}

pub fn first_result_prints_its_group() -> Result(AssertionResult, String) {
  let result = passing_result()
  let FormatIncrementalResult(text: text, new_path: _new_path) =
    format_incremental_with_test_indent(result, [], 0)

  text
  |> should
  |> match_equal("Example Suite\n  ✓ passes\n")
  |> require_match("expected the incremental output")
}
