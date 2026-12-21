import dream_test/gherkin/step_trie.{
  type DefinitionError, type StepTrie, insert, new,
}
import dream_test/gherkin/types.{GivenPhase}

pub fn empty_cart_trie() -> Result(StepTrie(String), DefinitionError) {
  new()
  |> insert(
    phase: GivenPhase,
    pattern: "I have an empty cart",
    handler: "empty",
  )
}
