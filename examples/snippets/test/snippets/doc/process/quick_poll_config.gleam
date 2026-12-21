import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{PollConfig, quick_poll_config}
import dream_test/types.{type AssertionResult}

pub fn quick_waits_one_second() -> Result(AssertionResult, String) {
  quick_poll_config()
  |> should
  |> match_equal(PollConfig(timeout_ms: 1000, interval_ms: 10))
  |> require_match("expected quick_poll_config to be 1000ms/10ms")
}
