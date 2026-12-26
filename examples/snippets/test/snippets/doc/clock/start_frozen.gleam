import dream_test/clock.{get_clock, get_time, start_frozen}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

import gleam/option.{None}

pub fn tests() {
  describe("clock.start_frozen", [
    it("Start at a chosen instant", fn() {
      // Arrange
      let frozen = start_frozen(42, None)
      // Act
      let observed = get_time(get_clock(frozen))
      // Assert
      observed
      |> should
      |> match_equal(42)
      |> require_match("Start at a chosen instant")
    }),
  ])
}
