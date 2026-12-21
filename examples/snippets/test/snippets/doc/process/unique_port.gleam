import dream_test/matchers.{match_between, require_match, should}
import dream_test/process.{unique_port}
import dream_test/types.{type AssertionResult}

pub fn unique_port_is_in_the_safe_range() -> Result(AssertionResult, String) {
  unique_port()
  |> should
  |> match_between(10_000, 60_000)
  |> require_match("expected unique_port to be within 10k..60k")
}
