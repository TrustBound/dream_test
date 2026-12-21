import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{Ready, quick_poll_config, run_until_ready}
import dream_test/types.{type AssertionResult}

pub fn ready_when_check_is_true() -> Result(AssertionResult, String) {
  run_until_ready(quick_poll_config(), always_true)
  |> should
  |> match_equal(Ready(True))
  |> require_match("expected await_ready to return Ready(True)")
}

fn always_true() -> Bool {
  True
}
