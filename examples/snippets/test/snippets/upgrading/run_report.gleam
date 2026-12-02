import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/runner.{new, run}
import dream_test/types.{failed}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("types.failed", [
    it("is True after a failed test", fn() {
      let report = new([failing_suite()]) |> run()

      report
      |> failed()
      |> should
      |> be_equal(True)
      |> or_fail_with("expected failures to be present")
    }),
  ])
}

fn failing_suite() {
  describe("failing suite", [
    it("fails", fn() {
      1
      |> should
      |> be_equal(2)
      |> or_fail_with("intentional failure for the types.failed example")
    }),
  ])
}
