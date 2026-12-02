import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/process.{get_count, increment, start_counter}
import dream_test/types.{type AssertionResult}

pub fn two_increments_count_two() -> Result(AssertionResult, String) {
  let counter = start_counter()
  increment(counter)
  increment(counter)

  get_count(counter)
  |> should
  |> be_equal(2)
  |> or_fail_with("expected counter to be 2")
}
