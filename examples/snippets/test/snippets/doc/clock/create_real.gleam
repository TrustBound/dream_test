import dream_test/clock.{create_real, get_time}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("clock.create_real", [
    it("Read real monotonic time", fn() {
      // Arrange
      let source = create_real()
      let before = get_time(source)
      // Act
      let observed = get_time(source) >= before
      // Assert
      observed
      |> should
      |> match_equal(True)
      |> require_match("Read real monotonic time")
    }),
  ])
}
