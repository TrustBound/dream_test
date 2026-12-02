import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/process.{Ready, await_ready, quick_poll_config}
import dream_test/types.{type AssertionResult}

fn always_true() -> Bool {
  True
}

pub fn ready_when_check_is_true() -> Result(AssertionResult, String) {
  await_ready(quick_poll_config(), always_true)
  |> should
  |> be_equal(Ready(True))
  |> or_fail_with("expected await_ready to return Ready(True)")
}
