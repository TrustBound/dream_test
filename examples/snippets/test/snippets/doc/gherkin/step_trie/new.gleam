import dream_test/gherkin/types.{GivenPhase}
import dream_test/internal/gherkin/step_trie.{type StepTrie, insert, new}

pub fn empty_cart_trie() -> Result(StepTrie(String), String) {
  new()
  |> insert(
    phase: GivenPhase,
    pattern: "I have an empty cart",
    handler: "empty",
  )
}
