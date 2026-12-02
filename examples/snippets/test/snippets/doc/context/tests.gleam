import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/runner.{new, run, silent}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type Status, Passed, full_name, report_tests}
import dream_test/unit.{describe, it}
import gleam/list.{map}
import snippets/doc/context/setup.{server_suite}
import snippets/doc/context/value.{cart_suite}

fn statuses(suite: TestSuite) -> List(#(List(String), Status)) {
  new([suite])
  |> silent()
  |> run()
  |> report_tests
  |> map(fn(result) { #(full_name(result.groups, result.name), result.status) })
}

pub fn tests() -> TestSuite {
  describe("Doc examples: context", [
    it("value.cart_suite passes with the fixed context", fn() {
      // Act
      let result = statuses(cart_suite())

      // Assert
      result
      |> should
      |> be_equal([#(["Cart", "starts empty"], Passed)])
      |> or_fail_with("expected the cart test to pass")
    }),
    it("setup.server_suite passes with the setup context", fn() {
      // Act
      let result = statuses(server_suite())

      // Assert
      result
      |> should
      |> be_equal([#(["Server", "answers a ping"], Passed)])
      |> or_fail_with("expected the server test to pass")
    }),
  ])
}
