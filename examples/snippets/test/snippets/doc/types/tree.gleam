import dream_test/types.{type Tree, AssertionOk, Test, Tree, Unit, WithInput}
import gleam/option.{None}

pub fn math_tree() -> Tree(Nil) {
  Tree(initial: Nil, name: "math", tags: [], tests: [
    Test(
      name: "adds",
      tags: [],
      kind: Unit,
      run: WithInput(fn(_context) { Ok(AssertionOk) }),
      timeout_ms: None,
      source: None,
    ),
  ])
}
