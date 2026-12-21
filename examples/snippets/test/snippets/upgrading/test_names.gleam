import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{add_before_each_test, new, run}
import dream_test/types.{type TestInfo, TestInfo, Unit, get_full_name}
import dream_test/unit.{describe, it}
import gleam/io.{println}
import gleam/option.{None}
import gleam/string.{join}

pub fn tests() {
  describe("Test labels", [
    it("joins the group names and the test name", fn() {
      // Act
      let actual_value =
        TestInfo(
          name: "adds",
          groups: ["Cart", "add"],
          tags: [],
          kind: Unit,
          source: None,
        )
        |> test_label

      // Assert
      actual_value
      |> should
      |> match_equal("Cart > add > adds")
      |> require_match("expected the full test name")
    }),
  ])
}

pub fn main() {
  new([tests()])
  |> add_before_each_test(before_each_test_hook)
  |> run()
}

fn before_each_test_hook(info: TestInfo) -> Result(Nil, String) {
  println("test: " <> test_label(info))
  Ok(Nil)
}

fn test_label(info: TestInfo) -> String {
  get_full_name(info.groups, info.name)
  |> join(" > ")
}
