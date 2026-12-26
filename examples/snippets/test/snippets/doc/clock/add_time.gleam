import dream_test/clock.{add_time, start_frozen}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

import gleam/option.{None}

pub fn tests() {
  describe("clock.add_time", [
    it("Advance from a negative reading", fn() {
      // Arrange
      let frozen = start_frozen(-5, None)
      // Act
      let observed = add_time(frozen, 10)
      // Assert
      observed
      |> should
      |> match_equal(Ok(5))
      |> require_match("Advance from a negative reading")
    }),
  ])
}
