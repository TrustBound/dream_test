import dream_test/matchers.{match_snapshot, require_match, should}
import dream_test/types.{type AssertionResult}

pub fn hello_matches_snapshot() -> Result(AssertionResult, String) {
  let path = "./build/doc_examples/match_snapshot_example.snap"
  "hello"
  |> should
  |> match_snapshot(path)
  |> require_match("expected snapshot match")
}
