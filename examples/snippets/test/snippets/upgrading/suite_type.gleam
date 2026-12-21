import dream_test/context.{value}
import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/runner.{new, run}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import dream_test/unit_context

pub fn suite() -> TestSuite {
  describe("suite", [
    it("passes", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn context_suite() -> TestSuite {
  unit_context.describe("context suite", value(41), [
    unit_context.it("gets 41", fn(number: Int) {
      // Act
      let actual_value = number

      // Assert
      actual_value
      |> should
      |> match_equal(41)
      |> require_match("expected 41")
    }),
  ])
}

pub fn main() {
  new([suite(), context_suite()])
  |> run()
}

pub fn tests() {
  context_suite()
}
