import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite, from_tree}
import dream_test/types.{type AssertionResult, tree}
import dream_test/unit_context.{it}

fn is_41(number: Int) -> Result(AssertionResult, String) {
  number
  |> should
  |> be_equal(41)
  |> or_fail_with("expected 41")
}

pub fn numbers_suite() -> TestSuite {
  from_tree(tree("numbers", 41, [it("is 41", is_41)]))
}
