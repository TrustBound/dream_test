import dream_test/matchers.{match_equal, require_match, should}
import dream_test/sandbox.{run_catching}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}

pub fn tests() -> TestSuite {
  describe("run_catching", [
    it("returns the value of a function that returns", fn() {
      // Act
      let actual_value = run_catching(double, 61)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(122))
      |> require_match("expected Ok(122)")
    }),
  ])
}

fn double(number: Int) -> Int {
  number * 2
}
