import dream_test/matchers.{match_snapshot_inspect, require_match, should}
import dream_test/types.{type AssertionResult}
import gleam/option.{Some}

pub fn some_one_matches_snapshot() -> Result(AssertionResult, String) {
  let path = "./build/doc_examples/match_snapshot_inspect_example.snap"
  Some(1)
  |> should
  |> match_snapshot_inspect(path)
  |> require_match("expected inspect snapshot match")
}
