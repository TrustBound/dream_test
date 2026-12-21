import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd.{
  FormatIncrementalPartsResult, format_incremental_parts_with_test_indent,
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

pub fn parts_hold_the_header_and_the_test_line() -> Result(
  AssertionResult,
  String,
) {
  let result = passing_result()
  let FormatIncrementalPartsResult(
    headers: headers,
    test_line: test_line,
    new_path: _new_path,
  ) = format_incremental_parts_with_test_indent(result, [], 0)

  #(headers, test_line)
  |> should
  |> match_equal(#("Example Suite\n", "  ✓ passes\n"))
  |> require_match("expected the incremental parts")
}
