import dream_test/matchers.{match_equal, require_match, should}
import dream_test/timing.{now_us}
import dream_test/types.{type AssertionResult}

pub fn now_us_never_goes_back() -> Result(AssertionResult, String) {
  let first = now_us()
  let second = now_us()
  let is_monotonic = second >= first

  is_monotonic
  |> should
  |> match_equal(True)
  |> require_match("expected now_us to be monotonic")
}
