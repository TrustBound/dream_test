import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{new, run, silent}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type Status, Passed, get_full_name, get_tests}
import dream_test/unit.{describe, it}
import gleam/list.{map}
import gleam/option.{Some}
import snippets/doc/suite/from_tree.{numbers_suite}
import snippets/doc/suite/group.{all_suites}
import snippets/doc/suite/join.{checkout_suite}
import snippets/doc/suite/module.{run_all_suites}
import snippets/doc/suite/name.{cart_name}
import snippets/doc/suite/new.{server_suite} as _
import snippets/doc/suite/run.{run_one_suite} as _
import snippets/doc/suite/tests_of_suite.{cart_test_names}
import snippets/doc/suite/with_source.{cart_suite_with_source}

pub fn tests() -> TestSuite {
  describe("Doc examples: suite", [
    it("run_one_suite runs the test of the suite", fn() {
      // Act
      let result = run_one_suite()

      // Assert
      #(
        map(result.results, fn(test_result) {
          #(test_result.name, test_result.status)
        }),
        result.hook_failures,
        result.completed,
      )
      |> should
      |> match_equal(#([#("starts empty", Passed)], [], 1))
      |> require_match("expected one passed test and a count of one")
    }),
    it("module.run_all_suites passes the test of each suite", fn() {
      // Act
      let result =
        run_all_suites()
        |> get_tests
        |> map(fn(test_result) { #(test_result.name, test_result.status) })

      // Assert
      result
      |> should
      |> match_equal([
        #("passes", Passed),
        #("is 41", Passed),
        #("Keeping a word", Passed),
      ])
      |> require_match("expected the three suites to pass")
    }),
    it("from_tree.numbers_suite passes with the context 41", fn() {
      // Act
      let result = statuses(numbers_suite())

      // Assert
      result
      |> should
      |> match_equal([#(["numbers", "is 41"], Passed)])
      |> require_match("expected the numbers test to pass")
    }),
    it("new.server_suite passes with the setup context", fn() {
      // Act
      let result = statuses(server_suite())

      // Assert
      result
      |> should
      |> match_equal([#(["server", "answers"], Passed)])
      |> require_match("expected the server test to pass")
    }),
    it("name.cart_name is Cart", fn() {
      // Act
      let result = cart_name()

      // Assert
      result
      |> should
      |> match_equal("Cart")
      |> require_match("expected the name Cart")
    }),
    it("tests_of_suite.cart_test_names lists the test names", fn() {
      // Act
      let result = cart_test_names()

      // Assert
      result
      |> should
      |> match_equal(["is empty"])
      |> require_match("expected the test is empty")
    }),
    it("group.all_suites puts all in front of each test", fn() {
      // Act
      let result = statuses(all_suites())

      // Assert
      result
      |> should
      |> match_equal([
        #(["all", "Plain", "passes"], Passed),
        #(["all", "Numbers", "is 41"], Passed),
      ])
      |> require_match("expected the group name first")
    }),
    it("join.checkout_suite keeps the names of each test", fn() {
      // Act
      let result = statuses(checkout_suite())

      // Assert
      result
      |> should
      |> match_equal([
        #(["Cart", "starts empty"], Passed),
        #(["Payment", "takes a card"], Passed),
      ])
      |> require_match("expected the names of the joined suites")
    }),
    it("with_source.cart_suite_with_source sets the source", fn() {
      // Act
      let result =
        suite.tests(cart_suite_with_source())
        |> map(fn(info) { info.source })

      // Assert
      result
      |> should
      |> match_equal([Some("cart_test")])
      |> require_match("expected the source cart_test")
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
