import dream_test/clock.{add_time, get_clock, get_time, start_frozen}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

import gleam/option.{None}

pub fn tests() {
  describe("clock.get_time", [
    it("Read a frozen clock", fn() {
      // Arrange
      let frozen = start_frozen(10, None)
      let source = get_clock(frozen)
      let assert Ok(_) = add_time(frozen, 3)
      // Act
      let observed = get_time(source)
      // Assert
      observed
      |> should
      |> match_equal(13)
      |> require_match("Read a frozen clock")
    }),
  ])
}
