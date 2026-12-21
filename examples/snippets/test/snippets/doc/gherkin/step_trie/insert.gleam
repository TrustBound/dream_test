import dream_test/gherkin/step_trie.{
  type DefinitionError, type StepTrie, insert, new,
}
import dream_test/gherkin/types.{GivenPhase}

pub fn item_count_trie() -> Result(StepTrie(String), DefinitionError) {
  new()
  |> insert(phase: GivenPhase, pattern: "I have {int} items", handler: "count")
}
