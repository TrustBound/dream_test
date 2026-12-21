import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult, NoInput, call}

pub fn no_input_ignores_the_input() -> Result(AssertionResult, String) {
  call(NoInput(setup), Nil)
  |> should
  |> match_equal(Ok(Nil))
  |> require_match("a NoInput callback should ignore the input")
}

fn setup() -> Result(Nil, String) {
  Ok(Nil)
}
