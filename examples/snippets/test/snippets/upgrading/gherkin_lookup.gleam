import dream_test/gherkin/step_trie.{
  CapturedFloat, StepMatch, format_definition_error, insert, lookup,
}
import dream_test/gherkin/steps.{
  type StepContext, find_step, format_step_error, get_int, given, validate,
}
import dream_test/gherkin/types.{GivenPhase, ThenPhase}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/option.{Some}
import gleam/result.{map_error, try}

pub fn tests() {
  describe("Step lookup", [
    it("can extract an int capture", fn() {
      // Arrange
      let registry =
        steps.new(initial: 0) |> given("I have {int} items", step_count)

      // Act
      use matched <- try(
        find_step(registry, GivenPhase, "I have 3 items")
        |> map_error(format_step_error),
      )
      use count <- try(
        get_int(matched.captures, 0) |> map_error(format_step_error),
      )

      // Assert
      count
      |> should
      |> match_equal(3)
      |> require_match("expected captured int to be 3")
    }),
    it("lookup finds the most specific pattern and captures typed values", fn() {
      // Arrange
      use trie <- try(
        step_trie.new()
        |> insert(
          phase: GivenPhase,
          pattern: "I have an empty cart",
          handler: "empty",
        )
        |> map_error(format_definition_error),
      )
      use trie <- try(
        insert(
          trie,
          phase: GivenPhase,
          pattern: "I have {int} items",
          handler: "count",
        )
        |> map_error(format_definition_error),
      )
      use trie <- try(
        insert(
          trie,
          phase: ThenPhase,
          pattern: "the total is ${float}USD",
          handler: "total_usd",
        )
        |> map_error(format_definition_error),
      )

      // Act
      let actual_value = lookup(trie, ThenPhase, "the total is $19.99USD")

      // Assert
      actual_value
      |> should
      |> match_equal(
        Some(
          StepMatch(handler: "total_usd", captures: [
            CapturedFloat(19.99),
          ]),
        ),
      )
      |> require_match("expected float capture for $19.99USD")
    }),
    it("validate reports a pattern defined twice in one phase", fn() {
      // Act
      let actual_value =
        steps.new(initial: 0)
        |> given("I have {int} items", step_count)
        |> given("I have {int} items", step_count)
        |> validate
        |> map_error(format_step_error)

      // Assert
      actual_value
      |> should
      |> match_equal(Error(
        "Duplicate step definition: Given \"I have {int} items\" is already defined. Each pattern can have one definition for each of Given, When and Then.",
      ))
      |> require_match("expected a duplicate step definition error")
    }),
  ])
}

fn step_count(_count: Int, context: StepContext) {
  get_int(context.captures, 0) |> map_error(format_step_error)
}
