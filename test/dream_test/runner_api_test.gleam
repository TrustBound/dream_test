import dream_test/concurrency_probe.{type Probe, peak, start}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/parallel.{ParallelConfig}
import dream_test/runner.{
  type TestInfo, add_suites, add_suites_with_config, default_timeout_ms,
  filter_tests, max_concurrency, new,
}
import dream_test/types.{AssertionOk, Passed, TimedOut, full_name, report_tests}
import dream_test/unit.{describe, it, with_tags}
import gleam/erlang/process.{sleep_forever}
import gleam/list.{contains, map, repeat}
import gleam/result.{try}

pub fn tests() {
  describe("dream_test/runner", [
    it("runs suites and returns results", fn() {
      let suite = describe("s", [it("t", fn() { Ok(AssertionOk) })])
      let results =
        new([suite])
        |> runner.run()
        |> report_tests
      let assert [r] = results
      r.status |> should |> be_equal(Passed) |> or_fail_with("test should pass")
    }),

    it("filters which tests execute with filter_tests", fn() {
      let suite =
        describe("s", [
          it("a", fn() { Ok(AssertionOk) }) |> with_tags(["smoke"]),
          it("b", fn() { panic as "should not run" }),
        ])

      let results =
        new([suite])
        |> filter_tests(is_smoke)
        |> runner.run()
        |> report_tests

      let assert [r] = results
      r.name
      |> should
      |> be_equal("a")
      |> or_fail_with("should run only the smoke test")
    }),

    it("can add suites with a per-suite execution config override", fn() {
      let ok_suite =
        describe("ok", [
          it("passes", fn() { Ok(AssertionOk) }),
        ])

      let slow_suite =
        describe("slow", [
          it("times out", fn() {
            sleep_forever()
            Ok(AssertionOk)
          }),
        ])

      let timeout_config =
        ParallelConfig(max_concurrency: 4, default_timeout_ms: 10)

      let results =
        new([])
        |> default_timeout_ms(500)
        |> add_suites([ok_suite])
        |> add_suites_with_config(timeout_config, [slow_suite])
        |> runner.run()
        |> report_tests

      let assert [r1, r2] = results

      use _ <- try(
        full_name(r1.groups, r1.name)
        |> should
        |> be_equal(["ok", "passes"])
        |> or_fail_with("expected first suite to run first"),
      )

      use _ <- try(
        r1.status
        |> should
        |> be_equal(Passed)
        |> or_fail_with("expected ok suite test to pass"),
      )

      r2.status
      |> should
      |> be_equal(TimedOut)
      |> or_fail_with(
        "expected slow suite test to time out via override config",
      )
    }),

    it(
      "per-suite max_concurrency override can mix sequential and parallel suites in one run",
      fn() {
        // A probe with a barrier of 4 lets no test go on until four tests
        // of its suite run at the same time. Without the override, both
        // suites run four tests at the same time. With the override, the
        // sequential suite runs one test at a time while the other suite
        // still runs four at the same time. The 2 second timeouts are
        // safety limits that a passing run never reaches.
        let parallel_a = start(4)
        let parallel_b = start(4)
        let parallel_statuses =
          new([
            probe_suite("parallel_suite", parallel_a),
            probe_suite("sequential_suite", parallel_b),
          ])
          |> max_concurrency(4)
          |> default_timeout_ms(2000)
          |> runner.run()
          |> report_tests
          |> map(fn(r) { r.status })

        let seq_config =
          ParallelConfig(max_concurrency: 1, default_timeout_ms: 2000)

        let mixed_a = start(4)
        let mixed_b = start(1)
        let mixed_statuses =
          new([])
          |> add_suites([probe_suite("parallel_suite", mixed_a)])
          |> add_suites_with_config(seq_config, [
            probe_suite("sequential_suite", mixed_b),
          ])
          |> max_concurrency(4)
          |> default_timeout_ms(2000)
          |> runner.run()
          |> report_tests
          |> map(fn(r) { r.status })

        #(
          parallel_statuses,
          peak(parallel_a),
          peak(parallel_b),
          mixed_statuses,
          peak(mixed_a),
          peak(mixed_b),
        )
        |> should
        |> be_equal(#(repeat(Passed, 8), 4, 4, repeat(Passed, 8), 4, 1))
        |> or_fail_with(
          "expected the sequential suite to run one test at a time only with its override",
        )
      },
    ),
  ])
}

fn is_smoke(info: TestInfo) -> Bool {
  contains(info.tags, "smoke")
}

fn probe_suite(name: String, probe: Probe) {
  describe(name, [
    it("t1", fn() { concurrency_probe.run(probe) }),
    it("t2", fn() { concurrency_probe.run(probe) }),
    it("t3", fn() { concurrency_probe.run(probe) }),
    it("t4", fn() { concurrency_probe.run(probe) }),
  ])
}
