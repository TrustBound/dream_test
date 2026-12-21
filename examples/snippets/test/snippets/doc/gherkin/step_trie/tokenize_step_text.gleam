import dream_test/gherkin/step_trie.{split_step_text}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn quoted_run_stays_one_word() -> Result(AssertionResult, String) {
  split_step_text("I add \"Red Widget\" and pay $19.99USD")
  |> should
  |> match_equal(["I", "add", "\"Red Widget\"", "and", "pay", "$19.99USD"])
  |> require_match("expected tokenization to keep the quoted run")
}
