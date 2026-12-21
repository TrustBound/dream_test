import dream_errors.{NotFound}
import dream_test/coverage.{SourceDirectoryNotFound}
import dream_test/errors.{coverage_error_to_error}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/coverage.{format_coverage_error} as _
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("CoverageError", [
    it("preserves SourceDirectoryNotFound as the cause", fn() {
      // Arrange
      let cause = SourceDirectoryNotFound("src/gone")
      // Act
      let mapped = coverage_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(NotFound(format_coverage_error(cause), cause))
      |> require_match(
        "expected NotFound with the original SourceDirectoryNotFound cause",
      )
    }),
  ])
}
