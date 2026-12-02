import dream_test/matchers.{be_equal, or_fail_with, should, succeed}
import dream_test/runner.{new, run, silent}
import dream_test/types.{SetupFailed, report_tests}
import dream_test/unit.{before_each, describe, it}
import gleam/io.{println}
import gleam/list.{map}

pub fn setup_failure_tests() {
  describe("Setup failures", [
    before_each(fn() { Error("could not connect to database") }),
    it("will not run", fn() {
      // This won't execute.
      println("nope")
      Ok(succeed())
    }),
  ])
}

pub fn tests() {
  describe("Setup failure example", [
    it("reports the test as SetupFailed without running its body", fn() {
      new([setup_failure_tests()])
      |> silent()
      |> run()
      |> report_tests
      |> map(fn(result) { result.status })
      |> should
      |> be_equal([SetupFailed])
      |> or_fail_with("expected one SetupFailed result")
    }),
  ])
}
