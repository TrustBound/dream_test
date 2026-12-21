import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{
  type AssertionResult, BeforeAllSuitesHook, get_setup_hook_name,
}

pub fn before_all_suites_builder_name() -> Result(AssertionResult, String) {
  get_setup_hook_name(BeforeAllSuitesHook)
  |> should
  |> match_equal("before_all_suites")
  |> require_match("expected the builder name")
}
