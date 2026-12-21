import dream_test/types.{
  type AssertionFailure, type MatchResult, AssertionFailure, MatchFailed,
  MatchOk,
}
import gleam/option.{None}

pub fn have_failure_operator(
  result: MatchResult(a),
  expected_operator: String,
) -> MatchResult(AssertionFailure) {
  case result {
    MatchOk(_) ->
      MatchFailed(AssertionFailure(
        operator: "have_failure_operator",
        message: "expected MatchFailed("
          <> expected_operator
          <> ") but got MatchOk",
        payload: None,
      ))

    MatchFailed(failure) -> match_operator(failure, expected_operator)
  }
}

fn match_operator(failure: AssertionFailure, expected_operator: String) {
  case failure.operator == expected_operator {
    True -> MatchOk(failure)
    False ->
      MatchFailed(AssertionFailure(
        operator: "have_failure_operator",
        message: "expected operator "
          <> expected_operator
          <> " but got "
          <> failure.operator,
        payload: None,
      ))
  }
}
