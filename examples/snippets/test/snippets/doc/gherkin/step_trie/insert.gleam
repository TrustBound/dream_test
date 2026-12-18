import dream_test/gherkin/step_trie.{type StepTrie, insert, new}
import dream_test/gherkin/types.{GivenPhase}

pub fn item_count_trie() -> Result(StepTrie(String), String) {
  new()
  |> insert(phase: GivenPhase, pattern: "I have {int} items", handler: "count")
}
