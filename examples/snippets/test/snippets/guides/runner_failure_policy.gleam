import dream_test/matchers.{match_true, require_match, should, succeed}
import dream_test/runner.{new, run, set_test_filter, silent}
import dream_test/types.{failed}
import dream_test/unit.{after_all, describe, it}

pub fn tests() {
  describe("The run report", [
    it("fails a run whose cleanup failed", fn() {
      // Act
      let report =
        new([suite_with_a_failed_cleanup()])
        |> silent()
        |> run()

      // Assert
      failed(report)
      |> should
      |> match_true()
      |> require_match("a failed teardown should fail the run")
    }),
    it("fails a run that ran no test", fn() {
      // Act
      let report =
        new([suite_with_a_failed_cleanup()])
        |> set_test_filter(fn(_info) { False })
        |> silent()
        |> run()

      // Assert
      failed(report)
      |> should
      |> match_true()
      |> require_match("a run with no test should fail")
    }),
  ])
}

/// Every test passes, but the cleanup fails.
fn suite_with_a_failed_cleanup() {
  describe("Uploads", [
    after_all(fn() { Error("could not delete the upload folder") }),
    it("stores a file", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}
