import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite, build_from_tree}
import dream_test/types.{
  type Node, BeforeAll, NoInput, Test, Tree, Unit, WithInput,
}
import gleam/int.{to_string}
import gleam/list.{map}
import gleam/option.{None}

pub fn tests() -> TestSuite {
  build_from_tree(
    Tree(initial: Nil, name: "doubling", tags: [], tests: [
      BeforeAll(NoInput(check_tables)),
      ..map(doubling_cases(), doubling_test)
    ]),
  )
}

fn doubling_cases() -> List(#(Int, Int)) {
  [#(1, 2), #(2, 4), #(21, 42)]
}

fn check_tables() -> Result(Nil, String) {
  Ok(Nil)
}

fn doubling_test(pair: #(Int, Int)) -> Node(Nil) {
  let #(input, expected) = pair
  Test(
    name: "doubles " <> to_string(input),
    tags: [],
    kind: Unit,
    run: WithInput(fn(_context: Nil) {
      input * 2
      |> should
      |> match_equal(expected)
      |> require_match("wrong double")
    }),
    timeout_ms: None,
    source: None,
  )
}
