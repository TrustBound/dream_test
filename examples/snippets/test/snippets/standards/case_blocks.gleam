//// The "Pattern matching blocks" example of STANDARDS.md: a branch with
//// more than one expression needs curly braces.

import dream_test/types.{type Node, Group, Test, get_full_name}
import gleam/list.{append}

import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/unit.{describe, it}

pub fn collect_test_names(
  name_prefix: List(String),
  nodes: List(Node(Nil)),
  names: List(List(String)),
) -> List(List(String)) {
  case nodes {
    [] -> names
    [node, ..rest] ->
      collect_test_names(
        name_prefix,
        rest,
        append(names, names_of_node(name_prefix, node)),
      )
  }
}

pub fn tests() {
  describe("STANDARDS.md: a branch with curly braces", [
    it("collects the full names of the tests", fn() {
      // Arrange
      let nodes = [
        it("adds", fn() {
          // Act
          let outcome = succeed()

          // Assert
          Ok(outcome)
        }),
        Group(name: "nested", tags: [], tests: [
          it("subtracts", fn() {
            // Act
            let outcome = succeed()

            // Assert
            Ok(outcome)
          }),
        ]),
      ]

      // Act
      let names = collect_test_names(["math"], nodes, [])

      // Assert
      names
      |> should
      |> match_equal([["math", "adds"], ["math", "nested", "subtracts"]])
      |> require_match("the names should have their group path")
    }),
  ])
}

fn names_of_node(
  name_prefix: List(String),
  node: Node(Nil),
) -> List(List(String)) {
  case node {
    Test(name: name, ..) -> [get_full_name(groups: name_prefix, name: name)]

    Group(name: name, tests: tests, ..) ->
      collect_test_names(append(name_prefix, [name]), tests, [])

    _ -> []
  }
}
