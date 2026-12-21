import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{default_poll_config, run_until_some}
import dream_test/types.{type AssertionResult}

pub fn ready_with_the_ok_value() -> Result(AssertionResult, String) {
  run_until_some(default_poll_config(), always_forty_two)
  |> should
  |> match_equal(Ok(42))
  |> require_match("expected run_until_some to return Ok(42)")
}

fn always_forty_two() -> Result(Int, Nil) {
  Ok(42)
}
