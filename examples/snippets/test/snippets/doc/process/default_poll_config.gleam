import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{PollConfig, default_poll_config}
import dream_test/types.{type AssertionResult}

pub fn default_waits_five_seconds() -> Result(AssertionResult, String) {
  default_poll_config()
  |> should
  |> match_equal(PollConfig(timeout_ms: 5000, interval_ms: 50))
  |> require_match("expected default_poll_config to be 5000ms/50ms")
}
