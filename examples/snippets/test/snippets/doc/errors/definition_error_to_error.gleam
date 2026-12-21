import dream_errors.{Conflict}
import dream_test/errors.{definition_error_to_error}
import dream_test/gherkin/step_trie.{
  DuplicateDefinition, format_definition_error,
}
import dream_test/gherkin/types.{GivenPhase}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("DefinitionError", [
    it("preserves DuplicateDefinition as the cause", fn() {
      // Arrange
      let cause = DuplicateDefinition(GivenPhase, "a shop")
      // Act
      let mapped = definition_error_to_error(cause)
      // Assert
      mapped
      |> should
      |> match_equal(Conflict(format_definition_error(cause), cause))
      |> require_match(
        "expected Conflict with the original DuplicateDefinition cause",
      )
    }),
  ])
}
