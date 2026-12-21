import dream_test/gherkin/step_trie.{FloatParam, LiteralText, parse_step_pattern}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn float_with_prefix_and_suffix_splits_into_segments() -> Result(
  AssertionResult,
  String,
) {
  parse_step_pattern("the total is ${float}USD")
  |> should
  |> match_equal([
    [LiteralText("the")],
    [LiteralText("total")],
    [LiteralText("is")],
    [
      LiteralText("$"),
      FloatParam,
      LiteralText("USD"),
    ],
  ])
  |> require_match(
    "expected ${float}USD to split into literal + FloatParam segments",
  )
}
