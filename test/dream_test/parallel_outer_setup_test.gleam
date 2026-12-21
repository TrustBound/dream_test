import dream_test/matchers.{match_equal, require_match, should}
import dream_test/parallel.{
  type OuterSetup, type ParallelConfig, type RunTreeParallelWithReporterResult,
  ParallelConfig, RunTreeParallelWithReporterConfig, SetupRunning, SetupStopped,
  default_config, run_tree_parallel_with_reporter,
}
import dream_test/sandbox.{format_exit_reason}
import dream_test/types.{
  type AssertionResult, type SetupHook, type Status, type TestResult, type Tree,
  AssertionOk, BeforeAllSuitesHook, BeforeEachSuiteHook, Passed, SetupFailed,
}
import dream_test/unit.{before_all, describe, group, it}
import gleam/erlang/process.{
  type Down, type Monitor, type Pid, type Subject, kill, new_selector,
  new_subject, receive, select_specific_monitor, selector_receive,
  selector_receive_forever, send, sleep_forever, spawn_unlinked,
}
import gleam/list.{map}
import gleam/option.{None}

/// What a test sees of the result: each test, and each outer setup.
type Summary {
  Summary(
    tests: List(#(String, Status, List(#(String, String)))),
    setups: List(#(SetupHook, SetupState)),
  )
}

type SetupState {
  Running
  Stopped(reason: String, not_run: List(List(String)))
}

pub fn tests() {
  describe("dream_test/parallel outer setups", [
    it("a stopped outer setup gives SetupFailed to each test", fn() {
      // Arrange
      let reports = new_subject()

      // Act
      let actual_value =
        types.tree("suite", Nil, [
          before_all(fn() {
            send(reports, "before_all ran")
            Ok(Nil)
          }),
          it("a", passing_test),
          group("inner", [it("b", passing_test)]),
        ])
        |> run_in_setups([
          SetupStopped(
            setup: BeforeAllSuitesHook,
            path: [],
            reason: "Boom",
            not_run: [["first", "z"]],
          ),
        ])
        |> summary
        |> with_report(reports)

      // Assert
      actual_value
      |> should
      |> match_equal(#(
        Summary(
          tests: [
            #("a", SetupFailed, [
              #(
                "before_all_suites",
                "not run: the setup from before_all_suites stopped (Boom)",
              ),
            ]),
            #("b", SetupFailed, [
              #(
                "before_all_suites",
                "not run: the setup from before_all_suites stopped (Boom)",
              ),
            ]),
          ],
          setups: [
            #(
              BeforeAllSuitesHook,
              Stopped("Boom", [
                ["first", "z"],
                ["suite", "a"],
                ["suite", "inner", "b"],
              ]),
            ),
          ],
        ),
        Error(Nil),
      ))
      |> require_match("no hook or test should run after the setup stopped")
    }),

    it("a setup whose check gives an error is stopped", fn() {
      // Act
      let actual_value =
        types.tree("suite", Nil, [it("a", passing_test)])
        |> run_in_setups([
          SetupRunning(
            setup: BeforeEachSuiteHook,
            path: ["suite"],
            check_setup_process: fn() { Error("Boom") },
          ),
        ])
        |> summary

      // Assert
      actual_value
      |> should
      |> match_equal(
        Summary(
          tests: [
            #("a", SetupFailed, [
              #(
                "before_each_suite",
                "not run: the setup from before_each_suite in \"suite\" stopped (Boom)",
              ),
            ]),
          ],
          setups: [#(BeforeEachSuiteHook, Stopped("Boom", [["suite", "a"]]))],
        ),
      )
      |> require_match("a failed check should make the setup stopped")
    }),

    it("a scope whose check gives Ok stays alive and its tests run", fn() {
      // Act
      let actual_value =
        types.tree("suite", Nil, [it("a", passing_test)])
        |> run_in_setups([
          SetupRunning(
            setup: BeforeAllSuitesHook,
            path: [],
            check_setup_process: fn() { Ok(Nil) },
          ),
        ])
        |> summary

      // Assert
      actual_value
      |> should
      |> match_equal(
        Summary(tests: [#("a", Passed, [])], setups: [
          #(BeforeAllSuitesHook, Running),
        ]),
      )
      |> require_match("the test should run while the scope is alive")
    }),

    it("the outermost stopped setup is the failure of a test", fn() {
      // Act
      let actual_value =
        types.tree("suite", Nil, [it("a", passing_test)])
        |> run_in_setups([
          SetupStopped(
            setup: BeforeAllSuitesHook,
            path: [],
            reason: "outer",
            not_run: [],
          ),
          SetupStopped(
            setup: BeforeEachSuiteHook,
            path: ["suite"],
            reason: "inner",
            not_run: [],
          ),
        ])
        |> summary

      // Assert
      actual_value
      |> should
      |> match_equal(
        Summary(
          tests: [
            #("a", SetupFailed, [
              #(
                "before_all_suites",
                "not run: the setup from before_all_suites stopped (outer)",
              ),
            ]),
          ],
          setups: [
            #(BeforeAllSuitesHook, Stopped("outer", [["suite", "a"]])),
            #(BeforeEachSuiteHook, Stopped("inner", [])),
          ],
        ),
      )
      |> require_match("the run scope should be the failure")
    }),

    it(
      "a setup that stops while the tests run stops the tests not started",
      fn() {
        // Arrange
        let setup_process = spawn_unlinked(fn() { sleep_forever() })
        let monitor = process.monitor(setup_process)
        // Act
        let observed_value =
          types.tree("suite", Nil, [
            it("a", fn() {
              // Act
              kill_and_wait(setup_process)

              // Assert
              Ok(AssertionOk)
            }),
            it("b", passing_test),
          ])
          |> run_with_concurrency_one([
            SetupRunning(
              setup: BeforeAllSuitesHook,
              path: [],
              check_setup_process: fn() { check_process(monitor) },
            ),
          ])
          |> summary
        // Assert
        observed_value
        |> should
        |> match_equal(
          Summary(
            tests: [
              #("a", Passed, []),
              #("b", SetupFailed, [
                #(
                  "before_all_suites",
                  "not run: the setup from before_all_suites stopped (killed)",
                ),
              ]),
            ],
            setups: [
              #(BeforeAllSuitesHook, Stopped("killed", [["suite", "b"]])),
            ],
          ),
        )
        |> require_match("b should not start after the setup stopped")
      },
    ),
  ])
}

fn run_in_setups(
  tree: Tree(Nil),
  setups: List(OuterSetup),
) -> RunTreeParallelWithReporterResult {
  run_with_config(tree, default_config(), setups)
}

fn run_with_concurrency_one(
  tree: Tree(Nil),
  setups: List(OuterSetup),
) -> RunTreeParallelWithReporterResult {
  run_with_config(
    tree,
    ParallelConfig(max_concurrency: 1, default_timeout_ms: 1000),
    setups,
  )
}

fn run_with_config(
  tree: Tree(Nil),
  config: ParallelConfig,
  setups: List(OuterSetup),
) -> RunTreeParallelWithReporterResult {
  run_tree_parallel_with_reporter(RunTreeParallelWithReporterConfig(
    config: config,
    tree: tree,
    progress_reporter: None,
    write: ignore,
    total: 0,
    completed: 0,
    runner_before_each_test: [],
    runner_after_each_test: [],
    outer_setups: setups,
  ))
}

fn summary(result: RunTreeParallelWithReporterResult) -> Summary {
  Summary(
    tests: map(result.results, test_summary),
    setups: map(result.outer_setups, setup_summary),
  )
}

fn test_summary(
  result: TestResult,
) -> #(String, Status, List(#(String, String))) {
  #(
    result.name,
    result.status,
    map(result.failures, fn(failure) { #(failure.operator, failure.message) }),
  )
}

fn setup_summary(setup: OuterSetup) -> #(SetupHook, SetupState) {
  case setup {
    SetupRunning(setup: setup, path: _, check_setup_process: _) -> #(
      setup,
      Running,
    )
    SetupStopped(setup: setup, path: _, reason: reason, not_run: not_run) -> #(
      setup,
      Stopped(reason, not_run),
    )
  }
}

fn with_report(
  value: value,
  reports: Subject(report),
) -> #(value, Result(report, Nil)) {
  #(value, receive(reports, 0))
}

/// `Ok(Nil)` while the monitored process is alive, or `Error(reason)` with
/// its exit reason after it stopped.
fn check_process(monitor: Monitor) -> Result(Nil, String) {
  let selector =
    new_selector()
    |> select_specific_monitor(monitor, down_reason)
  case selector_receive(selector, 0) {
    Ok(reason) -> Error(reason)
    Error(Nil) -> Ok(Nil)
  }
}

fn down_reason(down: Down) -> String {
  format_exit_reason(down.reason)
}

fn passing_test() -> Result(AssertionResult, String) {
  // Act
  let outcome = AssertionOk

  // Assert
  Ok(outcome)
}

fn ignore(_text: String) -> Nil {
  Nil
}

/// Kill a process and wait until it has exited.
fn kill_and_wait(pid: Pid) -> Nil {
  let monitor = process.monitor(pid)
  kill(pid)
  new_selector()
  |> select_specific_monitor(monitor, fn(_down) { Nil })
  |> selector_receive_forever
}
