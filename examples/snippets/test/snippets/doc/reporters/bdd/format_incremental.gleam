import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd.{FormatIncrementalResult, format_incremental}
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

pub fn new_path_is_the_describe_path() -> Result(AssertionResult, String) {
  let FormatIncrementalResult(text: _text, new_path: new_path) =
    format_incremental(passing_result(), [])

  new_path
  |> should
  |> match_equal(["Example Suite"])
  |> require_match("expected new_path to be the describe path")
}
