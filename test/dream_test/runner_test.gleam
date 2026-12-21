import dream_test/concurrency_probe.{type Probe, peak, start}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/parallel.{ParallelConfig}
import dream_test/runner.{
  type TestInfo, add_suites, add_suites_with_config, new, set_default_timeout_ms,
  set_max_concurrency, set_test_filter,
}
import dream_test/types.{AssertionOk, Passed, TimedOut, get_full_name, get_tests}
import dream_test/unit.{describe, it, with_tags}
import gleam/erlang/process.{sleep_forever}
import gleam/list.{contains, map, repeat}
import gleam/result.{try}

pub fn tests() {
  describe("dream_test/runner", [
    it("runs suites and returns results", fn() {
      // Arrange
      let suite =
        describe("s", [
          it("t", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])
      let results =
        new([suite])
        |> runner.run()
        |> get_tests
      let assert [r] = results

      // Act
      let actual_value = r.status

      // Assert
      actual_value
      |> should
      |> match_equal(Passed)
      |> require_match("test should pass")
    }),

    it("filters which tests execute with set_test_filter", fn() {
      // Arrange
      let suite =
        describe("s", [
          it("a", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          })
            |> with_tags(["smoke"]),
          it("b", fn() {
            // Act
            let reason = "should not run"

            // Assert
            panic as reason
          }),
        ])

      let results =
        new([suite])
        |> set_test_filter(is_smoke)
        |> runner.run()
        |> get_tests

      let assert [r] = results

      // Act
      let actual_value = r.name

      // Assert
      actual_value
      |> should
      |> match_equal("a")
      |> require_match("should run only the smoke test")
    }),

    it("can add suites with a per-suite execution config override", fn() {
      // Arrange
      let ok_suite =
        describe("ok", [
          it("passes", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])

      let slow_suite =
        describe("slow", [
          it("times out", fn() {
            // Act
            sleep_forever()

            // Assert
            Ok(AssertionOk)
          }),
        ])

      let timeout_config =
        ParallelConfig(max_concurrency: 4, default_timeout_ms: 10)

      let results =
        new([])
        |> set_default_timeout_ms(500)
        |> add_suites([ok_suite])
        |> add_suites_with_config(timeout_config, [slow_suite])
        |> runner.run()
        |> get_tests

      let assert [r1, r2] = results

      use _ <- try(
        get_full_name(r1.groups, r1.name)
        |> should
        |> match_equal(["ok", "passes"])
        |> require_match("expected first suite to run first"),
      )

      use _ <- try(
        r1.status
        |> should
        |> match_equal(Passed)
        |> require_match("expected ok suite test to pass"),
      )
      // Act
      let observed_value = r2.status
      // Assert
      observed_value
      |> should
      |> match_equal(TimedOut)
      |> require_match(
        "expected slow suite test to time out via override config",
      )
    }),

    it(
      "per-suite set_max_concurrency override can mix sequential and parallel suites in one run",
      fn() {
        // Arrange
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
          |> set_max_concurrency(4)
          |> set_default_timeout_ms(2000)
          |> runner.run()
          |> get_tests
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
          |> set_max_concurrency(4)
          |> set_default_timeout_ms(2000)
          |> runner.run()
          |> get_tests
          |> map(fn(r) { r.status })

        // Act
        let actual_value = #(
          parallel_statuses,
          peak(parallel_a),
          peak(parallel_b),
          mixed_statuses,
          peak(mixed_a),
          peak(mixed_b),
        )

        // Assert
        actual_value
        |> should
        |> match_equal(#(repeat(Passed, 8), 4, 4, repeat(Passed, 8), 4, 1))
        |> require_match(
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
