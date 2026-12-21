import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult, get_full_name}

pub fn groups_then_test_name() -> Result(AssertionResult, String) {
  get_full_name(["Cart", "totals"], "adds tax")
  |> should
  |> match_equal(["Cart", "totals", "adds tax"])
  |> require_match("expected the group names, then the test name")
}
