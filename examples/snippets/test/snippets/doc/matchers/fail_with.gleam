import dream_test/matchers.{build_failure, succeed}
import dream_test/types.{type AssertionResult}

pub fn one_plus_one_is_two() -> Result(AssertionResult, String) {
  Ok(case 1 + 1 {
    2 -> succeed()
    _ -> build_failure("expected 1 + 1 to be 2")
  })
}
