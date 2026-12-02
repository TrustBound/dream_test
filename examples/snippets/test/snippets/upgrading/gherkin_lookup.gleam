import dream_test/gherkin/steps.{
  type StepContext, find_step, get_int, given, validate,
}
import dream_test/gherkin/types.{CapturedFloat, GivenPhase, StepMatch, ThenPhase}
import dream_test/internal/gherkin/step_trie.{insert, lookup}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/unit.{describe, it}
import gleam/option.{Some}
import gleam/result.{try}

fn step_count(_count: Int, context: StepContext) {
  get_int(context.captures, 0)
}

pub fn tests() {
  describe("Step lookup", [
    it("can extract an int capture", fn() {
      let registry =
        steps.new(initial: 0) |> given("I have {int} items", step_count)

      use matched <- try(find_step(registry, GivenPhase, "I have 3 items"))
      use count <- try(get_int(matched.captures, 0))

      count
      |> should
      |> be_equal(3)
      |> or_fail_with("expected captured int to be 3")
    }),
    it("lookup finds the most specific pattern and captures typed values", fn() {
      use trie <- try(
        step_trie.new()
        |> insert(
          phase: GivenPhase,
          pattern: "I have an empty cart",
          handler: "empty",
        ),
      )
      use trie <- try(insert(
        trie,
        phase: GivenPhase,
        pattern: "I have {int} items",
        handler: "count",
      ))
      use trie <- try(insert(
        trie,
        phase: ThenPhase,
        pattern: "the total is ${float}USD",
        handler: "total_usd",
      ))

      lookup(trie, ThenPhase, "the total is $19.99USD")
      |> should
      |> be_equal(
        Some(
          StepMatch(handler: "total_usd", captures: [
            CapturedFloat(19.99),
          ]),
        ),
      )
      |> or_fail_with("expected float capture for $19.99USD")
    }),
    it("validate reports a pattern defined twice in one phase", fn() {
      steps.new(initial: 0)
      |> given("I have {int} items", step_count)
      |> given("I have {int} items", step_count)
      |> validate
      |> should
      |> be_equal(Error(
        "Duplicate step definition: Given \"I have {int} items\" is already defined. Each pattern can have one definition for each of Given, When and Then.",
      ))
      |> or_fail_with("expected a duplicate step definition error")
    }),
  ])
}
