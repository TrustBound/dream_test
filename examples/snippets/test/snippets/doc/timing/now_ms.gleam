import dream_test/matchers.{match_equal, require_match, should}
import dream_test/timing.{now_ms}
import dream_test/types.{type AssertionResult}

pub fn now_ms_never_goes_back() -> Result(AssertionResult, String) {
  let first = now_ms()
  let second = now_ms()
  let is_monotonic = second >= first

  is_monotonic
  |> should
  |> match_equal(True)
  |> require_match("expected now_ms to be monotonic")
}
