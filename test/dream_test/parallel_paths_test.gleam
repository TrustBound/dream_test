//// Black-box tests of parallel runner paths: hook failures, timeouts and
//// crashes, in the parallel and the sequential executor.

import dream_test/context.{value}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/parallel.{default_config, run_tree_parallel}
import dream_test/reporters/progress
import dream_test/runner.{
  Output, add_after_each_test, add_before_each_test, output, run,
  set_default_timeout_ms, set_max_concurrency, set_progress_reporter, silent,
}
import dream_test/sandbox.{SandboxCompleted, SandboxConfig, run_isolated}
import dream_test/suite.{type TestSuite}
import dream_test/types.{
  type AssertionFailure, type AssertionResult, type HookFailure, type Node,
  type Status, type TestResult, AfterAllHook, AfterEachHook, AfterEachTestHook,
  AssertionFailure, AssertionOk, Failed, Passed, SetupFailed, Skipped,
  TeardownFailed, Test, TimedOut, Unit, WithInput, get_full_name,
  get_hook_failures, get_tests, tree,
}
import dream_test/unit.{
  after_all, after_each, before_all, before_each, describe, group, it, skip,
}
import dream_test/unit_context
import gleam/erlang/atom.{type Atom, create}
import gleam/erlang/process.{
  type Name, type Pid, type Selector, type Subject, is_alive, kill,
  named_subject, new_name, new_selector, new_subject, receive, receive_forever,
  register, select_map, select_specific_monitor, selector_receive_forever, self,
  send, sleep, sleep_forever, spawn_unlinked,
}
import gleam/list.{length, map, wrap}
import gleam/option.{type Option, None, Some}

/// The messages of a watch process: one test process says that it started,
/// and another test waits until that process has exited.
type Watch {
  Started(pid: Pid)
  WaitUntilGone(reply: Subject(Nil))
}

/// What a watch process gets: a message from a test, or the exit of the
/// process that started it or of the process that it watches.
type WatchEvent {
  FromTest(Watch)
  SetupProcessGone
  WatchedGone
}

pub fn tests() {
  describe("dream_test/parallel paths", [
    it("run_tree_parallel runs a tree", fn() {
      // Act
      let actual_value =
        run_tree_parallel(
          default_config(),
          tree("root", Nil, [
            it("passes", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        )
        |> get_tests
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([#(["root", "passes"], Passed, [])])
      |> require_match("run_tree_parallel should run the tree")
    }),

    it("a before_all failure gives SetupFailed in nested groups", fn() {
      // Act
      let actual_value =
        describe("root", [
          before_all(fn() { Error("nope") }),
          group("inner", [
            it("a", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
          group("other", [
            it("b", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> run_default
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(["root", "inner", "a"], SetupFailed, [failure("before_all", "nope")]),
        #(["root", "other", "b"], SetupFailed, [failure("before_all", "nope")]),
      ])
      |> require_match("tests in nested groups should give SetupFailed")
    }),

    it("a test that returns an error fails in parallel", fn() {
      // Act
      let actual_value =
        describe("root", [
          it("errors", fn() {
            // Act
            let failure = "bad"

            // Assert
            Error(failure)
          }),
        ])
        |> run_default
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([#(["root", "errors"], Failed, [failure("error", "bad")])])
      |> require_match("an Error result should fail the test")
    }),

    it("a test that returns an error fails in sequence", fn() {
      // Act
      let actual_value =
        describe("root", [
          it("errors", fn() {
            // Act
            let failure = "bad"

            // Assert
            Error(failure)
          }),
        ])
        |> run_sequential
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([#(["root", "errors"], Failed, [failure("error", "bad")])])
      |> require_match("an Error result should fail the test")
    }),

    it("a skipped test is skipped in sequence", fn() {
      // Act
      let actual_value =
        describe("root", [
          skip("skipped", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])
        |> run_sequential
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([#(["root", "skipped"], Skipped, [])])
      |> require_match("skip should give Skipped in sequence")
    }),

    it("a test that crashes fails in sequence", fn() {
      // Act
      let actual_value =
        describe("root", [
          it("crashes", fn() {
            // Act
            let outcome = erlang_error(create("boom"))

            // Assert
            outcome
          }),
        ])
        |> run_sequential
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(["root", "crashes"], Failed, [failure("crash", "error:boom")]),
      ])
      |> require_match("a crash should fail the test")
    }),

    it("a test that runs too long times out in sequence", fn() {
      // Act
      let actual_value =
        describe("root", [
          it("sleeps", block_forever),
        ])
        |> run_sequential_with_timeout(50)
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(["root", "sleeps"], TimedOut, [failure("timeout", "test timed out")]),
      ])
      |> require_match("a slow test should time out")
    }),

    it("a before_each failure gives SetupFailed in sequence", fn() {
      // Act
      let actual_value =
        describe("root", [
          before_each(fn() { Error("no setup") }),
          it("a", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])
        |> run_sequential
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(["root", "a"], SetupFailed, [failure("before_each", "no setup")]),
      ])
      |> require_match("a failing before_each should give SetupFailed")
    }),

    it(
      "a runner add_before_each_test failure gives SetupFailed in sequence",
      fn() {
        // Act
        let actual_value =
          runner.new([
            describe("root", [
              it("a", fn() {
                // Act
                let outcome = AssertionOk

                // Assert
                Ok(outcome)
              }),
            ]),
          ])
          |> set_max_concurrency(1)
          |> add_before_each_test(fn(_info) { Error("no runner setup") })
          |> silent()
          |> run()
          |> get_tests
          |> summaries

        // Assert
        actual_value
        |> should
        |> match_equal([
          #(["root", "a"], SetupFailed, [
            failure("before_each_test", "no runner setup"),
          ]),
        ])
        |> require_match("a failing before_each_test should give SetupFailed")
      },
    ),

    it("an after_each failure keeps the status of the test", fn() {
      // Act
      let actual_value =
        describe("root", [
          after_each(fn() { Error("no teardown") }),
          it("a", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])
        |> run_default
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([#(["root", "a"], Passed, [])])
      |> require_match("a failing after_each should not change the status")
    }),

    it("an after_each failure is a teardown failure of the test", fn() {
      // Act
      let actual_value =
        describe("root", [
          after_each(fn() { Error("no teardown") }),
          it("a", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])
        |> hook_failures_default

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(
          hook: AfterEachHook,
          path: ["root", "a"],
          message: "no teardown",
        ),
      ])
      |> require_match("a failing after_each should be a teardown failure")
    }),

    it("an after_each failure keeps the TimedOut status of a test", fn() {
      // Act
      let actual_value =
        describe("root", [
          after_each(fn() { Error("no teardown") }),
          timed_test("slow", Some(50), block_forever),
        ])
        |> run_default
        |> statuses

      // Assert
      actual_value
      |> should
      |> match_equal([#(["root", "slow"], TimedOut)])
      |> require_match("a failing after_each should not hide a timeout")
    }),

    it("an after_all failure adds no test result", fn() {
      // Act
      let actual_value =
        describe("root", [
          after_all(fn() { Error("no cleanup") }),
          it("a", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])
        |> run_default
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([#(["root", "a"], Passed, [])])
      |> require_match("a failing after_all should add no test result")
    }),

    it("an after_all failure is a teardown failure of the group", fn() {
      // Act
      let actual_value =
        describe("root", [
          after_all(fn() { Error("no cleanup") }),
          it("a", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])
        |> hook_failures_default

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(
          hook: AfterAllHook,
          path: ["root"],
          message: "no cleanup",
        ),
      ])
      |> require_match("a failing after_all should be a teardown failure")
    }),

    it("an after_all failure does not stop the next after_all", fn() {
      // Act
      let actual_value =
        describe("root", [
          after_all(fn() { Error("first") }),
          after_all(fn() { Error("second") }),
          it("a", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])
        |> hook_failures_default

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(hook: AfterAllHook, path: ["root"], message: "first"),
        TeardownFailed(hook: AfterAllHook, path: ["root"], message: "second"),
      ])
      |> require_match("every after_all should run")
    }),

    it("run_tree_parallel gives the hook failures", fn() {
      // Act
      let actual_value =
        run_tree_parallel(
          default_config(),
          tree("root", Nil, [
            after_all(fn() { Error("no cleanup") }),
            it("a", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        )
        |> get_hook_failures

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(
          hook: AfterAllHook,
          path: ["root"],
          message: "no cleanup",
        ),
      ])
      |> require_match("run_tree_parallel should give the hook failures")
    }),

    it("a before_all that crashes gives SetupFailed", fn() {
      // Act
      let actual_value =
        describe("root", [
          before_all(fn() { erlang_error(create("boom")) }),
          it("a", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])
        |> run_default
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(["root", "a"], SetupFailed, [
          failure("before_all", "hook crashed in root: error:boom"),
        ]),
      ])
      |> require_match("a crashing before_all should give SetupFailed")
    }),

    it("an after_each that runs too long is a teardown failure", fn() {
      // Act
      let actual_value =
        describe("root", [
          after_each(fn() {
            sleep_forever()
            Ok(Nil)
          }),
          it("a", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])
        |> hook_failures_sequential_with_timeout(50)

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(
          hook: AfterEachHook,
          path: ["root", "a"],
          message: "hook timed out in root",
        ),
      ])
      |> require_match("a slow after_each should be a teardown failure")
    }),

    it("an after_each that crashes is a teardown failure", fn() {
      // Act
      let actual_value =
        describe("root", [
          after_each(fn() { erlang_error(create("boom")) }),
          it("a", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])
        |> hook_failures_default

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(
          hook: AfterEachHook,
          path: ["root", "a"],
          message: "hook crashed in root: error:boom",
        ),
      ])
      |> require_match("a crashing after_each should be a teardown failure")
    }),

    it(
      "a runner add_before_each_test that runs too long gives SetupFailed",
      fn() {
        // Act
        let actual_value =
          runner.new([
            describe("root", [
              it("a", fn() {
                // Act
                let outcome = AssertionOk

                // Assert
                Ok(outcome)
              }),
            ]),
          ])
          |> set_max_concurrency(1)
          |> set_default_timeout_ms(50)
          |> add_before_each_test(fn(_info) {
            sleep_forever()
            Ok(Nil)
          })
          |> silent()
          |> run()
          |> get_tests
          |> summaries

        // Assert
        actual_value
        |> should
        |> match_equal([
          #(["root", "a"], SetupFailed, [
            failure("before_each_test", "hook timed out in root"),
          ]),
        ])
        |> require_match("a slow before_each_test should give SetupFailed")
      },
    ),

    it("a runner add_before_each_test that crashes gives SetupFailed", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("root", [
            it("a", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> add_before_each_test(fn(_info) { erlang_error(create("boom")) })
        |> silent()
        |> run()
        |> get_tests
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(["root", "a"], SetupFailed, [
          failure("before_each_test", "hook crashed in root: error:boom"),
        ]),
      ])
      |> require_match("a crashing before_each_test should give SetupFailed")
    }),

    it("a before_each hook that crashes gives SetupFailed", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("root", [
            before_each(fn() { erlang_error(create("boom")) }),
            it("a", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> silent()
        |> run()
        |> get_tests
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(["root", "a"], SetupFailed, [
          failure("before_each", "hook crashed in root: error:boom"),
        ]),
      ])
      |> require_match("a crashing before_each should give SetupFailed")
    }),

    it(
      "a runner add_after_each_test that runs too long is a teardown failure",
      fn() {
        // Act
        let actual_value =
          runner.new([
            describe("root", [
              it("a", fn() {
                // Act
                let outcome = AssertionOk

                // Assert
                Ok(outcome)
              }),
            ]),
          ])
          |> set_max_concurrency(1)
          |> set_default_timeout_ms(50)
          |> add_after_each_test(fn(_info) {
            sleep_forever()
            Ok(Nil)
          })
          |> silent()
          |> run()
          |> get_hook_failures

        // Assert
        actual_value
        |> should
        |> match_equal([
          TeardownFailed(
            hook: AfterEachTestHook,
            path: ["root", "a"],
            message: "hook timed out in root",
          ),
        ])
        |> require_match("a slow after_each_test should be a teardown failure")
      },
    ),

    it("a runner add_after_each_test that crashes is a teardown failure", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("root", [
            it("a", fn() {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])
        |> add_after_each_test(fn(_info) { erlang_error(create("boom")) })
        |> silent()
        |> run()
        |> get_hook_failures

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(
          hook: AfterEachTestHook,
          path: ["root", "a"],
          message: "hook crashed in root: error:boom",
        ),
      ])
      |> require_match(
        "a crashing after_each_test should be a teardown failure",
      )
    }),

    it("a timed-out test process has exited before its after_each runs", fn() {
      // before_each gives the pid of the test process to the after_each
      // hook. The body never returns, so it times out after its own 20ms;
      // the hooks get 60s, so they always finish. The test times out, and the
      // after_each hook runs in a new process. It must not see the old
      // process alive: that process could still own a table or a name.

      // Act
      let actual_value =
        unit_context.describe("root", value(self()), [
          unit_context.before_each(test_process),
          timed_context_test("hangs", 20, hang_with_context),
          unit_context.after_each(fail_if_alive),
        ])
        |> wrap
        |> runner.new
        |> set_default_timeout_ms(60_000)
        |> silent()
        |> run()
        |> get_hook_failures

      // Assert
      actual_value
      |> should
      |> match_equal([])
      |> require_match("the timed-out test process should be gone")
    }),

    it("a body that times out runs its after_each once", fn() {
      // Arrange
      // The body never returns and times out after 20ms. The hooks get the
      // default timeout of 60s, so after_each always finishes. The test is
      // TimedOut, and after_each runs exactly once: the loop reads every
      // message of the killed process before it starts the teardown.
      let calls = new_subject()

      // Act
      let actual_value =
        runner.new([
          describe("root", [
            after_each(fn() { record_call(calls) }),
            timed_test("hangs", Some(20), block_forever),
          ]),
        ])
        |> set_default_timeout_ms(60_000)
        |> silent()
        |> run()
        |> get_tests
        |> map(test_status)
        |> fn(statuses) { #(statuses, count_calls(calls, 0)) }

      // Assert
      actual_value
      |> should
      |> match_equal(#([TimedOut], 1))
      |> require_match("after_each should run once after a timeout")
    }),

    it("an after_each that times out runs once, and the next one runs", fn() {
      // Arrange
      // The first after_each never returns and times out. The loop keeps it
      // as the step that timed out, so it does not run again, and runs the
      // second after_each in a new process. The second after_each only
      // sends a message, so it ends long before the 1s hook timeout.
      let first_calls = new_subject()
      let second_calls = new_subject()
      let report =
        runner.new([
          describe("root", [
            after_each(fn() { record_call_then_block(first_calls) }),
            after_each(fn() { record_call(second_calls) }),
            timed_test("passes", Some(60_000), pass),
          ]),
        ])
        |> set_default_timeout_ms(1000)
        |> silent()
        |> run()

      // Act
      let actual_value = #(
        length(get_hook_failures(report)),
        count_calls(first_calls, 0),
        count_calls(second_calls, 0),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(#(1, 1, 1))
      |> require_match("each after_each should run once after a hook timeout")
    }),

    it("a test with its own timeout times out while another runs on", fn() {
      // Arrange
      // The runner hook holds each worker for 30ms before the bodies start.
      // The 20ms deadline of "short" counts from the start of its body.
      // "short" never ends, and "long" waits until the process of "short"
      // has exited, so "short" times out while "long" still runs.
      let watch = start_watch()

      // Act
      let actual_value =
        runner.new([
          describe("root", [
            timed_test("short", Some(20), fn() { start_then_block(watch) }),
            timed_test("long", None, fn() { pass_when_gone(watch) }),
          ]),
        ])
        |> add_before_each_test(fn(_info) {
          sleep(30)
          Ok(Nil)
        })
        |> silent()
        |> run()
        |> get_tests
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(["root", "short"], TimedOut, [failure("timeout", "test timed out")]),
        #(["root", "long"], Passed, []),
      ])
      |> require_match("the short test should time out and the long one pass")
    }),

    it("a test past its deadline during a slow progress write times out", fn() {
      // Each progress write takes 100ms. While the runner writes the line of
      // "fast", the 50ms deadline of the body of "slow" passes. The runner
      // checks the deadline after the write, so "slow" times out.
      // Act
      let actual_value =
        runner.new([
          describe("root", [
            timed_test("slow", None, block_forever),
            // "fast" has its own long timeout, so a slow machine cannot
            // make it time out.
            timed_test("fast", Some(60_000), pass),
          ]),
        ])
        |> set_default_timeout_ms(50)
        |> set_progress_reporter(progress.new())
        |> output(
          Output(out: fn(_text) { sleep(100) }, error: fn(_text) { Nil }),
        )
        |> run()
        |> get_tests
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([
        #(["root", "slow"], TimedOut, [failure("timeout", "test timed out")]),
        #(["root", "fast"], Passed, []),
      ])
      |> require_match("the slow test should time out after the slow write")
    }),

    it("a worker killed from outside fails its test", fn() {
      // The first test kills its own test process. The parallel run must
      // give a failed result for it and go on, so the sandbox deadline is
      // never met.

      // Act
      let actual_value =
        run_isolated(
          SandboxConfig(timeout_ms: 2000, show_crash_reports: False),
          run_suite_that_kills_a_worker,
          Nil,
        )

      // Assert
      actual_value
      |> should
      |> match_equal(
        SandboxCompleted([
          #(["root", "kills its worker"], Failed, [
            failure("crash", "worker crashed in root: killed"),
          ]),
          #(["root", "passes"], Passed, []),
        ]),
      )
      |> require_match("a killed worker should fail its test, not hang")
    }),

    it("a test with its own timeout runs in sequence", fn() {
      // Act
      let actual_value =
        describe("root", [timed_test("own", Some(1000), pass)])
        |> run_sequential
        |> summaries

      // Assert
      actual_value
      |> should
      |> match_equal([#(["root", "own"], Passed, [])])
      |> require_match("a test with its own timeout should pass")
    }),
  ])
}

/// A test with its own timeout.
fn timed_test(
  name: String,
  timeout_ms: Option(Int),
  body: fn() -> Result(AssertionResult, String),
) -> Node(Nil) {
  Test(
    name: name,
    tags: [],
    kind: Unit,
    run: WithInput(fn(_nil) { body() }),
    timeout_ms: timeout_ms,
    source: None,
  )
}

/// A test with a context and its own timeout.
fn timed_context_test(
  name: String,
  timeout_ms: Int,
  body: fn(Pid) -> Result(AssertionResult, String),
) -> Node(Pid) {
  Test(
    name: name,
    tags: [],
    kind: Unit,
    run: WithInput(body),
    timeout_ms: Some(timeout_ms),
    source: None,
  )
}

fn pass() -> Result(AssertionResult, String) {
  Ok(AssertionOk)
}

fn test_process(_pid: Pid) -> Result(Pid, String) {
  Ok(self())
}

fn hang_with_context(_pid: Pid) -> Result(AssertionResult, String) {
  block_forever()
}

fn fail_if_alive(pid: Pid) -> Result(Nil, String) {
  case is_alive(pid) {
    True -> Error("the test process is still alive")
    False -> Ok(Nil)
  }
}

/// A body that never returns, so its test can only time out.
fn block_forever() -> Result(AssertionResult, String) {
  // Act
  sleep_forever()
  // Assert
  Ok(AssertionOk)
}

/// Start a watch process under a new name. The name is registered before
/// this function returns, so the tests can always send to it. The watch
/// process stops when the process that started it exits, so it never
/// outlives its test.
fn start_watch() -> Name(Watch) {
  let setup_process = self()
  let name = new_name("dream_test_watch")
  let pid =
    spawn_unlinked(fn() {
      let monitor = process.monitor(setup_process)
      new_selector()
      |> select_map(named_subject(name), FromTest)
      |> select_specific_monitor(monitor, fn(_down) { SetupProcessGone })
      |> watch(None, None)
    })
  let assert Ok(Nil) = register(pid, name)
  name
}

fn watch(
  selector: Selector(WatchEvent),
  started: Option(Pid),
  waiting: Option(Subject(Nil)),
) -> Nil {
  case started, waiting {
    Some(pid), Some(reply) -> {
      let monitor = process.monitor(pid)
      let selector =
        select_specific_monitor(selector, monitor, fn(_down) { WatchedGone })
      wait_until_gone(selector, reply)
    }
    _, _ -> receive_watch_event(selector, waiting, started)
  }
}

/// Answer `reply` when the watched process exits. Stop without an answer
/// when the setup process exits first.
fn wait_until_gone(selector: Selector(WatchEvent), reply: Subject(Nil)) -> Nil {
  case selector_receive_forever(selector) {
    WatchedGone -> send(reply, Nil)
    SetupProcessGone -> Nil
    FromTest(_) -> wait_until_gone(selector, reply)
  }
}

/// Tell `watch` which process this test is, then never return.
fn start_then_block(watch: Name(Watch)) -> Result(AssertionResult, String) {
  send(named_subject(watch), Started(self()))
  block_forever()
}

/// Pass when the test process that started at `watch` has exited.
fn pass_when_gone(watch: Name(Watch)) -> Result(AssertionResult, String) {
  let reply = new_subject()
  send(named_subject(watch), WaitUntilGone(reply))
  receive_forever(reply)
  Ok(AssertionOk)
}

fn run_suite_that_kills_a_worker(
  _input: Nil,
) -> List(#(List(String), Status, List(AssertionFailure))) {
  let watch = start_watch()
  describe("root", [
    it("kills its worker", fn() {
      // Act
      let outcome = kill_worker_then_pass(watch)

      // Assert
      outcome
    }),
    timed_test("passes", None, fn() { pass_when_gone(watch) }),
  ])
  |> run_default
  |> summaries
}

/// The body runs in the test process, so the body kills that process. It
/// first tells `watch` which process it is, so "passes" still runs when the
/// worker is killed.
fn kill_worker_then_pass(
  watch: Name(Watch),
) -> Result(AssertionResult, String) {
  send(named_subject(watch), Started(self()))
  kill(self())
  Ok(AssertionOk)
}

fn run_default(suite: TestSuite) -> List(TestResult) {
  runner.new([suite])
  |> silent()
  |> run()
  |> get_tests
}

fn run_sequential(suite: TestSuite) -> List(TestResult) {
  runner.new([suite])
  |> set_max_concurrency(1)
  |> silent()
  |> run()
  |> get_tests
}

fn run_sequential_with_timeout(
  suite: TestSuite,
  timeout_ms: Int,
) -> List(TestResult) {
  runner.new([suite])
  |> set_max_concurrency(1)
  |> set_default_timeout_ms(timeout_ms)
  |> silent()
  |> run()
  |> get_tests
}

fn failure(operator: String, message: String) -> AssertionFailure {
  AssertionFailure(operator: operator, message: message, payload: None)
}

fn summaries(
  results: List(TestResult),
) -> List(#(List(String), Status, List(AssertionFailure))) {
  map(results, fn(result) {
    #(get_full_name(result.groups, result.name), result.status, result.failures)
  })
}

@external(erlang, "erlang", "error")
fn erlang_error(reason: Atom) -> a

fn hook_failures_default(suite: TestSuite) -> List(HookFailure) {
  runner.new([suite])
  |> silent()
  |> run()
  |> get_hook_failures
}

fn hook_failures_sequential_with_timeout(
  suite: TestSuite,
  timeout_ms: Int,
) -> List(HookFailure) {
  runner.new([suite])
  |> set_max_concurrency(1)
  |> set_default_timeout_ms(timeout_ms)
  |> silent()
  |> run()
  |> get_hook_failures
}

fn statuses(results: List(TestResult)) -> List(#(List(String), Status)) {
  map(results, fn(result) {
    #(get_full_name(result.groups, result.name), result.status)
  })
}

fn record_call(calls: Subject(Nil)) -> Result(Nil, String) {
  send(calls, Nil)
  Ok(Nil)
}

fn record_call_then_block(calls: Subject(Nil)) -> Result(Nil, String) {
  send(calls, Nil)
  sleep_forever()
  Ok(Nil)
}

fn count_calls(calls: Subject(Nil), count: Int) -> Int {
  case receive(calls, 0) {
    Ok(Nil) -> count_calls(calls, count + 1)
    Error(Nil) -> count
  }
}

fn test_status(result: TestResult) -> Status {
  result.status
}

fn receive_watch_event(
  selector: Selector(WatchEvent),
  waiting: Option(Subject(Nil)),
  started: Option(Pid),
) {
  case selector_receive_forever(selector) {
    FromTest(Started(pid)) -> watch(selector, Some(pid), waiting)
    FromTest(WaitUntilGone(reply)) -> watch(selector, started, Some(reply))
    SetupProcessGone | WatchedGone -> Nil
  }
}
