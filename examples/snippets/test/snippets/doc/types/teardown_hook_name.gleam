import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{
  type AssertionResult, AfterEachSuiteHook, get_teardown_hook_name,
}

pub fn after_each_suite_builder_name() -> Result(AssertionResult, String) {
  get_teardown_hook_name(AfterEachSuiteHook)
  |> should
  |> match_equal("after_each_suite")
  |> require_match("expected the builder name")
}
