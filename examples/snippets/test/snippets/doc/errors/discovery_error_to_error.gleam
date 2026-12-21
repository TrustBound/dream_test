import dream_errors.{Failed}
import dream_test/discover.{SearchFailed, format_discovery_error}
import dream_test/errors.{discovery_error_to_error}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("DiscoveryError", [
    it("preserves SearchFailed as the cause", fn() {
      // Arrange
      let cause = SearchFailed(["first", "second"])
      // Act
      let mapped = discovery_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Failed(format_discovery_error(cause), cause))
      |> require_match("expected Failed with the original SearchFailed cause")
    }),
  ])
}
