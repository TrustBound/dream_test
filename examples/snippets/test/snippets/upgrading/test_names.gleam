import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/runner.{before_each_test, new, run}
import dream_test/types.{type TestInfo, TestInfo, Unit, full_name}
import dream_test/unit.{describe, it}
import gleam/io.{println}
import gleam/option.{None}
import gleam/string.{join}

pub fn tests() {
  describe("Test labels", [
    it("joins the group names and the test name", fn() {
      TestInfo(
        name: "adds",
        groups: ["Cart", "add"],
        tags: [],
        kind: Unit,
        source: None,
      )
      |> test_label
      |> should
      |> be_equal("Cart > add > adds")
      |> or_fail_with("expected the full test name")
    }),
  ])
}

pub fn main() {
  new([tests()])
  |> before_each_test(before_each_test_hook)
  |> run()
}

fn before_each_test_hook(info: TestInfo) -> Result(Nil, String) {
  println("test: " <> test_label(info))
  Ok(Nil)
}

fn test_label(info: TestInfo) -> String {
  full_name(info.groups, info.name)
  |> join(" > ")
}
