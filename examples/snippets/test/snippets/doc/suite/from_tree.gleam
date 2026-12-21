import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite, build_from_tree}
import dream_test/types.{type AssertionResult, tree}
import dream_test/unit_context.{it}

pub fn numbers_suite() -> TestSuite {
  build_from_tree(tree("numbers", 41, [it("is 41", assert_forty_one)]))
}

fn assert_forty_one(number: Int) -> Result(AssertionResult, String) {
  // Act
  let actual_value = number

  // Assert
  actual_value
  |> should
  |> match_equal(41)
  |> require_match("expected 41")
}
