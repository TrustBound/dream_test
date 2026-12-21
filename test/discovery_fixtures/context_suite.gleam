//// A test module whose `tests()` returns a `unit_context` suite with the
//// context 41, for discovery. Its test passes only when it gets 41.

import dream_test/context
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit_context.{describe, it}

pub fn tests() {
  describe("context_suite", context.value(41), [
    it("gets the context", check_context),
  ])
}

fn check_context(context: Int) {
  // Act
  let actual_value = context

  // Assert
  actual_value
  |> should
  |> match_equal(41)
  |> require_match("the test should get the context 41")
}
