//// A suite whose context comes from a setup: `unit_context.describe`
//// with `context.setup`.

import dream_test/context
import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/reporters/hook_failures
import dream_test/reporters/json
import dream_test/runner.{
  add_before_each_suite, new, run, set_default_timeout_ms, set_max_concurrency,
  set_test_filter, silent,
}
import dream_test/suite.{join}
import dream_test/types.{
  type AssertionFailure, type HookFailure, type RunReport, type Status,
  type TestInfo, type TestResult, AssertionFailure, BeforeEachSuiteHook,
  ContextSetupHook, ContextTeardownHook, Passed, SetupFailed, SetupStopped,
  TeardownFailed, get_full_name, get_hook_failures, get_tests, run_report,
}
import dream_test/unit.{describe, it}
import dream_test/unit_context
import gleam/erlang/process.{
  type Name, type Pid, type Subject, kill, named, new_name, new_selector,
  new_subject, receive, register, select_specific_monitor,
  selector_receive_forever, self, send, sleep_forever,
}
import gleam/int.{to_string}
import gleam/list.{map, reverse}
import gleam/option.{None}
import gleam/result
import gleam/string.{contains, slice}

pub fn tests() {
  describe("unit_context.describe with context.setup", [
    it("gives the value of the setup to each test, once", fn() {
      // Arrange
      let events = new_subject()
      let report =
        new([counted_suite(events)])
        |> set_max_concurrency(1)
        |> silent()
        |> run()

      // Act
      let actual_value = #(
        statuses(report),
        get_hook_failures(report),
        receive_all(events, []),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          [#(["server", "first"], Passed), #(["server", "second"], Passed)],
          [],
          ["setup", "first got 7", "second got 7", "teardown got 7"],
        ),
      )
      |> require_match("the setup should run once and the teardown last")
    }),

    it("does not run the setup when no test of the tree runs", fn() {
      // Arrange
      let events = new_subject()
      let report =
        new([plain_suite(), counted_suite(events)])
        |> set_test_filter(is_named(_, "passes"))
        |> silent()
        |> run()

      // Act
      let actual_value = #(statuses(report), receive_all(events, []))

      // Assert
      actual_value
      |> should
      |> match_equal(#([#(["plain", "passes"], Passed)], []))
      |> require_match("the setup should not run")
    }),

    it("does not run the setup of a tree with no test", fn() {
      // Arrange
      let events = new_subject()
      let report =
        new([
          unit_context.describe(
            "empty",
            context: context.setup(
              setup: fn() { send_and_give(events, "setup", 7) },
              teardown: fn(_value: Int) { send_ok(events, "teardown") },
            ),
            tests: [],
          ),
        ])
        |> silent()
        |> run()

      // Act
      let actual_value = #(statuses(report), receive_all(events, []))

      // Assert
      actual_value
      |> should
      |> match_equal(#([], []))
      |> require_match("the setup should not run")
    }),

    it("a setup error gives SetupFailed and no teardown", fn() {
      // Arrange
      let events = new_subject()
      let report =
        new([
          broken_suite(events, fn() { Error("port in use") }),
        ])
        |> silent()
        |> run()

      // Act
      let actual_value = #(
        failures(report),
        get_hook_failures(report),
        receive_all(events, []),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          [
            #(["broken", "first"], SetupFailed, [
              failure("context setup", "port in use"),
            ]),
            #(["broken", "second"], SetupFailed, [
              failure("context setup", "port in use"),
            ]),
          ],
          [],
          [],
        ),
      )
      |> require_match("each test should be SetupFailed")
    }),

    it("a setup that crashes gives SetupFailed and no teardown", fn() {
      // Arrange
      let events = new_subject()
      let report =
        new([broken_suite(events, crash)])
        |> silent()
        |> run()

      // Act
      let actual_value = #(
        map(failures(report), first_message_start),
        receive_all(events, []),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          [
            "the context setup crashed in broken: error:#{",
            "the context setup crashed in broken: error:#{",
          ],
          [],
        ),
      )
      |> require_match("each test should name the crash")
    }),

    it("a setup that times out gives SetupFailed and no teardown", fn() {
      // Arrange
      let events = new_subject()
      let report =
        new([broken_suite(events, wait_forever)])
        |> set_default_timeout_ms(20)
        |> silent()
        |> run()

      // Act
      let actual_value = #(failures(report), receive_all(events, []))

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          [
            #(["broken", "first"], SetupFailed, [
              failure("context setup", "the context setup timed out in broken"),
            ]),
            #(["broken", "second"], SetupFailed, [
              failure("context setup", "the context setup timed out in broken"),
            ]),
          ],
          [],
        ),
      )
      |> require_match("each test should name the timeout")
    }),

    it("a setup whose process stops records each test as not run", fn() {
      // Arrange
      let events = new_subject()
      let report =
        new([broken_suite(events, kill_self)])
        |> silent()
        |> run()

      // Act
      let actual_value = #(
        failures(report),
        get_hook_failures(report),
        receive_all(events, []),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          [
            #(["broken", "first"], SetupFailed, [stopped_failure()]),
            #(["broken", "second"], SetupFailed, [stopped_failure()]),
          ],
          [
            SetupStopped(
              setup: ContextSetupHook,
              path: ["broken"],
              reason: "killed",
              not_run: [["broken", "first"], ["broken", "second"]],
            ),
          ],
          [],
        ),
      )
      |> require_match("the stopped setup should list the tests")
    }),

    it("a teardown error is a teardown failure", fn() {
      // Arrange
      let report =
        new([
          unit_context.describe(
            "server",
            context: context.setup(
              setup: fn() { Ok(7) },
              teardown: fn(_value: Int) { Error("port still open") },
            ),
            tests: [
              unit_context.it("passes", fn(_value) {
                // Act
                let outcome = succeed()

                // Assert
                Ok(outcome)
              }),
            ],
          ),
        ])
        |> silent()
        |> run()

      // Act
      let actual_value = #(statuses(report), get_hook_failures(report))

      // Assert
      actual_value
      |> should
      |> match_equal(
        #([#(["server", "passes"], Passed)], [
          TeardownFailed(
            hook: ContextTeardownHook,
            path: ["server"],
            message: "port still open",
          ),
        ]),
      )
      |> require_match("the teardown failure should name the suite")
    }),

    it("a teardown that crashes is a teardown failure", fn() {
      // Arrange
      let report =
        new([
          unit_context.describe(
            "server",
            context: context.setup(setup: fn() { Ok(7) }, teardown: crash_with),
            tests: [
              unit_context.it("passes", fn(_value) {
                // Act
                let outcome = succeed()

                // Assert
                Ok(outcome)
              }),
            ],
          ),
        ])
        |> silent()
        |> run()

      // Act
      let actual_value =
        get_hook_failures(report)
        |> map(teardown_message_start)

      // Assert
      actual_value
      |> should
      |> match_equal(["the context teardown crashed in server: error:#{"])
      |> require_match("the teardown failure should name the crash")
    }),

    it("the reports name a failed context teardown in plain words", fn() {
      // Arrange
      let failures =
        new([
          unit_context.describe(
            "Server",
            context: context.setup(
              setup: fn() { Ok(7) },
              teardown: fn(_value: Int) { Error("port still open") },
            ),
            tests: [
              unit_context.it("passes", fn(_value) {
                // Act
                let outcome = succeed()

                // Assert
                Ok(outcome)
              }),
            ],
          ),
        ])
        |> silent()
        |> run()
        |> get_hook_failures

      // Act
      let actual_value = #(
        hook_failures.format(failures),
        json.format(
          run_report(tests: [], hook_failures: failures, reporter_crashes: []),
        )
          |> contains(
            "{\"kind\":\"teardown_failed\",\"hook\":\"context teardown\",\"path\":[\"Server\"],\"message\":\"port still open\"}",
          ),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(#(
        "Setup and teardown failures:\n  context teardown in Server\n    port still open\n",
        True,
      ))
      |> require_match("the reports should say context teardown")
    }),

    it("the reports name a stopped context setup in plain words", fn() {
      // Arrange
      let failures = [
        SetupStopped(
          setup: ContextSetupHook,
          path: ["Server"],
          reason: "killed",
          not_run: [["Server", "a"]],
        ),
      ]

      // Act
      let actual_value = #(
        hook_failures.format(failures),
        json.format(
          run_report(tests: [], hook_failures: failures, reporter_crashes: []),
        )
          |> contains(
            "{\"kind\":\"setup_stopped\",\"hook\":\"context setup\",\"path\":[\"Server\"],\"message\":\"killed\",\"not_run\":[[\"Server\",\"a\"]]}",
          ),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(#(
        "Setup and teardown failures:\n  context setup in \"Server\" stopped: the process that keeps its setup alive exited with killed.\n    These tests had not started and were not run:\n      Server > a\n",
        True,
      ))
      |> require_match("the reports should say context setup")
    }),

    it("a setup process that stops during the tests runs the teardown", fn() {
      // Arrange
      let events = new_subject()
      let report =
        new([
          unit_context.describe(
            "server",
            context: context.setup(
              setup: fn() { Ok(self()) },
              teardown: fn(_setup_process: Pid) { send_ok(events, "teardown") },
            ),
            tests: [
              unit_context.it("stops the setup", kill_and_wait),
              unit_context.it("never runs", fn(_setup_process) {
                // Act
                let outcome = succeed()

                // Assert
                Ok(outcome)
              }),
            ],
          ),
        ])
        |> set_max_concurrency(1)
        |> silent()
        |> run()

      // Act
      let actual_value = #(
        statuses(report),
        get_hook_failures(report),
        receive_all(events, []),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          [
            #(["server", "stops the setup"], Passed),
            #(["server", "never runs"], SetupFailed),
          ],
          [
            SetupStopped(
              setup: ContextSetupHook,
              path: ["server"],
              reason: "killed",
              not_run: [["server", "never runs"]],
            ),
          ],
          ["teardown"],
        ),
      )
      |> require_match("the teardown should run after the setup stopped")
    }),

    it("an outer setup that stopped skips the setup", fn() {
      // Arrange
      let events = new_subject()
      let setup_processes = new_name("before_each_suite_process")
      let report =
        new([
          join(name: "all", suites: [
            unit_context.describe("first", context.value(setup_processes), [
              unit_context.it(
                "stops the before_each_suite setup",
                kill_before_each_suite_process,
              ),
            ]),
            counted_suite(events),
          ]),
        ])
        |> add_before_each_suite(fn(_info) { register_self(setup_processes) })
        |> silent()
        |> run()

      // Act
      let actual_value = #(
        statuses(report),
        get_hook_failures(report),
        receive_all(events, []),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(
          [
            #(["first", "stops the before_each_suite setup"], Passed),
            #(["server", "first"], SetupFailed),
            #(["server", "second"], SetupFailed),
          ],
          [
            SetupStopped(
              setup: BeforeEachSuiteHook,
              path: ["all"],
              reason: "killed",
              not_run: [["server", "first"], ["server", "second"]],
            ),
          ],
          [],
        ),
      )
      |> require_match("the setup should not run after the outer one stopped")
    }),
  ])
}

/// A suite whose setup gives 7. Each step sends an event.
fn counted_suite(events: Subject(String)) {
  unit_context.describe(
    "server",
    context: context.setup(
      setup: fn() { send_and_give(events, "setup", 7) },
      teardown: fn(value: Int) {
        send_ok(events, "teardown got " <> to_string(value))
      },
    ),
    tests: [
      unit_context.it("first", fn(value) {
        // Act
        let outcome = report_value(events, "first", value)

        // Assert
        outcome
      }),
      unit_context.it("second", fn(value) {
        // Act
        let outcome = report_value(events, "second", value)

        // Assert
        outcome
      }),
    ],
  )
}

/// A suite with the setup `setup`. Its teardown sends an event.
fn broken_suite(events: Subject(String), setup: fn() -> Result(Int, String)) {
  unit_context.describe(
    "broken",
    context: context.setup(setup: setup, teardown: fn(_value: Int) {
      send_ok(events, "teardown")
    }),
    tests: [
      unit_context.it("first", fn(_value) {
        // Act
        let outcome = succeed()

        // Assert
        Ok(outcome)
      }),
      unit_context.it("second", fn(_value) {
        // Act
        let outcome = succeed()

        // Assert
        Ok(outcome)
      }),
    ],
  )
}

fn plain_suite() {
  describe("plain", [
    it("passes", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

fn report_value(events: Subject(String), name: String, value: Int) {
  send(events, name <> " got " <> to_string(value))
  Ok(succeed())
}

fn send_and_give(
  events: Subject(String),
  event: String,
  value: Int,
) -> Result(Int, String) {
  send(events, event)
  Ok(value)
}

fn send_ok(events: Subject(String), event: String) -> Result(Nil, String) {
  send(events, event)
  Ok(Nil)
}

/// Register the process of the hook under `name`.
fn register_self(name: Name(Nil)) -> Result(Nil, String) {
  register(self(), name)
  |> result.replace_error("the name is taken")
}

fn crash() -> Result(Int, String) {
  panic as "setup crash"
}

fn crash_with(_value: Int) -> Result(Nil, String) {
  panic as "teardown crash"
}

fn wait_forever() -> Result(Int, String) {
  sleep_forever()
  Ok(0)
}

fn kill_self() -> Result(Int, String) {
  kill(self())
  Ok(0)
}

/// Kill the process of the setup and wait until it is gone.
fn kill_and_wait(setup_process: Pid) {
  // Act
  kill_and_wait_for(setup_process)
  // Assert
  Ok(succeed())
}

/// Kill the process of the `before_each_suite` hook and wait until it is
/// gone.
fn kill_before_each_suite_process(name: Name(Nil)) {
  // Act
  let process = named(name)
  // Assert
  case process {
    Ok(setup_process) -> {
      kill_and_wait_for(setup_process)
      Ok(succeed())
    }
    Error(Nil) -> Error("the before_each_suite hook has no process")
  }
}

fn kill_and_wait_for(pid: Pid) -> Nil {
  let monitor = process.monitor(pid)
  kill(pid)
  let _down =
    new_selector()
    |> select_specific_monitor(monitor, fn(down) { down })
    |> selector_receive_forever
  Nil
}

fn is_named(info: TestInfo, name: String) -> Bool {
  info.name == name
}

fn stopped_failure() -> AssertionFailure {
  failure(
    "context setup",
    "not run: the context setup of \"broken\" stopped (killed)",
  )
}

fn failure(operator: String, message: String) -> AssertionFailure {
  AssertionFailure(operator: operator, message: message, payload: None)
}

fn statuses(report: RunReport) -> List(#(List(String), Status)) {
  map(get_tests(report), full_name_and_status)
}

fn full_name_and_status(result: TestResult) -> #(List(String), Status) {
  #(get_full_name(result.groups, result.name), result.status)
}

fn failures(
  report: RunReport,
) -> List(#(List(String), Status, List(AssertionFailure))) {
  map(get_tests(report), full_name_status_and_failures)
}

fn full_name_status_and_failures(
  result: TestResult,
) -> #(List(String), Status, List(AssertionFailure)) {
  #(get_full_name(result.groups, result.name), result.status, result.failures)
}

/// The first 45 characters of the first failure message of a result.
fn first_message_start(
  result: #(List(String), Status, List(AssertionFailure)),
) -> String {
  case result.2 {
    [first, ..] -> slice(first.message, 0, 45)
    [] -> ""
  }
}

/// The first 48 characters of the message of a teardown failure.
fn teardown_message_start(failure: HookFailure) -> String {
  case failure {
    TeardownFailed(message: message, ..) -> slice(message, 0, 48)
    SetupStopped(..) -> ""
  }
}

fn receive_all(
  subject: Subject(String),
  received_rev: List(String),
) -> List(String) {
  case receive(subject, 0) {
    Ok(item) -> receive_all(subject, [item, ..received_rev])
    Error(Nil) -> reverse(received_rev)
  }
}
