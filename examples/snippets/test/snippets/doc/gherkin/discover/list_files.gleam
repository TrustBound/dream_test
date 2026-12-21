import dream_test/gherkin/discover.{features, find_files}
import dream_test/matchers.{contain, match_ok, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn list_files_finds_the_cart_feature() -> Result(AssertionResult, String) {
  features("test/*.feature")
  |> find_files()
  |> should
  |> match_ok()
  |> contain("test/cart.feature")
  |> require_match("expected list_files to include test/cart.feature")
}
