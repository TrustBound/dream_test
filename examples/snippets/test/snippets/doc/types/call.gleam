import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult, WithInput, call}

pub fn with_input_gets_the_input() -> Result(AssertionResult, String) {
  call(WithInput(double), 21)
  |> should
  |> match_equal(42)
  |> require_match("a WithInput callback should get the input")
}

fn double(number: Int) -> Int {
  number * 2
}
