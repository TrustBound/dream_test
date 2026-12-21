import dream_test/concurrency_probe.{type Probe, peak, start}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{new, set_default_timeout_ms, set_max_concurrency}
import dream_test/types.{type Status, type TestResult, Passed, get_tests}
import dream_test/unit.{describe, it}
import gleam/list.{map}

pub fn tests() {
  describe("dream_test/parallel", [
    it("runs tests in parallel and keeps deterministic ordering", fn() {
      // Arrange
      // In the parallel run, no test goes on until all four run at the same
      // time, so the run completes only when the runner runs four tests at
      // the same time. The 2 second timeout is a safety limit: when the
      // runner runs the tests one by one, the first test times out instead
      // of the whole test. The serial run must never run two tests at the
      // same time.
      let parallel_probe = start(4)
      let par_results =
        new([probe_suite(parallel_probe)])
        |> set_max_concurrency(4)
        |> set_default_timeout_ms(2000)
        |> runner.run()
        |> get_tests

      let serial_probe = start(1)
      let serial_results =
        new([probe_suite(serial_probe)])
        |> set_max_concurrency(1)
        |> runner.run()
        |> get_tests

      // Act
      let actual_value = #(
        map(par_results, fn(r) { r.name }),
        statuses(par_results),
        peak(parallel_probe),
        statuses(serial_results),
        peak(serial_probe),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(#(
        ["t1", "t2", "t3", "t4"],
        [Passed, Passed, Passed, Passed],
        4,
        [Passed, Passed, Passed, Passed],
        1,
      ))
      |> require_match(
        "expected four tests at the same time in a deterministic order, and one at a time in the serial run",
      )
    }),
  ])
}

fn probe_suite(probe: Probe) {
  describe("p", [
    it("t1", fn() {
      // Act
      let outcome = concurrency_probe.run(probe)

      // Assert
      outcome
    }),
    it("t2", fn() {
      // Act
      let outcome = concurrency_probe.run(probe)

      // Assert
      outcome
    }),
    it("t3", fn() {
      // Act
      let outcome = concurrency_probe.run(probe)

      // Assert
      outcome
    }),
    it("t4", fn() {
      // Act
      let outcome = concurrency_probe.run(probe)

      // Assert
      outcome
    }),
  ])
}

fn statuses(results: List(TestResult)) -> List(Status) {
  map(results, fn(r) { r.status })
}
