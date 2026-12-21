//// Test mains for test/dream_test/no_tests_test.gleam.
////
//// Each function runs the dream_test runner on a run that runs no test.
//// The tests call them in a new `erl` process, so they can check the real
//// output and exit status.

import dream_test/reporters/bdd
import dream_test/runner.{
  type TestInfo, run, set_allow_no_tests, set_exit_on_failure,
  set_results_reporters, set_test_filter,
}
import dream_test/types.{AssertionOk}
import dream_test/unit.{describe, it}

/// A filter that keeps no test, with `exit_on_failure`.
pub fn filter_keeps_nothing() -> Nil {
  let _ =
    runner.new([cart_tests()])
    |> set_test_filter(keep_no_test)
    |> set_results_reporters([bdd.new()])
    |> set_exit_on_failure()
    |> run()
  Nil
}

/// A runner with no suites, with `exit_on_failure`.
pub fn no_suites() -> Nil {
  let _ =
    runner.new([])
    |> set_results_reporters([bdd.new()])
    |> set_exit_on_failure()
    |> run()
  Nil
}

/// A filter that keeps no test, with `exit_on_failure` and
/// `allow_no_tests`.
pub fn filter_keeps_nothing_allowed() -> Nil {
  let _ =
    runner.new([cart_tests()])
    |> set_test_filter(keep_no_test)
    |> set_results_reporters([bdd.new()])
    |> set_allow_no_tests()
    |> set_exit_on_failure()
    |> run()
  Nil
}

fn cart_tests() {
  describe("Cart", [
    it("starts empty", fn() {
      // Act
      let outcome = AssertionOk

      // Assert
      Ok(outcome)
    }),
  ])
}

fn keep_no_test(_info: TestInfo) -> Bool {
  False
}
