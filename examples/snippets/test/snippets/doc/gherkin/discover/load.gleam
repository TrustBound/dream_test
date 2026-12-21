import dream_test/gherkin/discover.{features, load}
import dream_test/matchers.{match_length, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn load_parses_one_feature() -> Result(AssertionResult, String) {
  let result = features("test/*.feature") |> load()

  result.features
  |> should
  |> match_length(1)
  |> require_match("expected one parsed feature")
}
