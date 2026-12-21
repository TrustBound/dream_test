import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{new, run, silent}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type Status, Passed, get_full_name, get_tests}
import dream_test/unit.{describe, it}
import gleam/list.{map}
import snippets/doc/context/setup.{server_suite}
import snippets/doc/context/value.{cart_suite}

pub fn tests() -> TestSuite {
  describe("Doc examples: context", [
    it("value.cart_suite passes with the fixed context", fn() {
      // Act
      let result = statuses(cart_suite())

      // Assert
      result
      |> should
      |> match_equal([#(["Cart", "starts empty"], Passed)])
      |> require_match("expected the cart test to pass")
    }),
    it("setup.server_suite passes with the setup context", fn() {
      // Act
      let result = statuses(server_suite())

      // Assert
      result
      |> should
      |> match_equal([#(["Server", "answers a ping"], Passed)])
      |> require_match("expected the server test to pass")
    }),
  ])
}

fn statuses(suite: TestSuite) -> List(#(List(String), Status)) {
  new([suite])
  |> silent()
  |> run()
  |> get_tests
  |> map(fn(result) {
    #(get_full_name(result.groups, result.name), result.status)
  })
}
