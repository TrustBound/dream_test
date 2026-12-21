//// Black-box tests of where suite-level and group-level hooks run.
////
//// A hook that starts a resource the way a user does, for example a pool
//// that links to the caller or an ETS table that the caller owns, must find
//// that resource alive in the tests that it serves. Each scope has one
//// setup process for its hooks, and each test has one process for its
//// hooks and its body. The runner waits for each hook with a timeout, so a
//// hook that never returns or kills its process does not stop the run.

import dream_test/context
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{format_start_error} as _
import dream_test/reporters/progress
import dream_test/runner.{
  type RunBuilder, Output, add_after_all_suites, add_after_each_suite,
  add_before_all_suites, add_before_each_suite, output, run,
  set_default_timeout_ms, set_max_concurrency, set_progress_reporter, silent,
}
import dream_test/sandbox.{
  type SandboxResult, SandboxCompleted, SandboxConfig, run_isolated,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{
  type AssertionResult, type HookFailure, type Status, type TestResult,
  AfterAllHook, AfterAllSuitesHook, AfterEachHook, AfterEachSuiteHook,
  AssertionFailure, AssertionOk, BeforeAllHook, BeforeAllSuitesHook,
  BeforeEachSuiteHook, Failed, Passed, SetupFailed, SetupStopped, TeardownFailed,
  TimedOut, get_hook_failures, get_tests,
}
import dream_test/unit.{describe, group, it}
import dream_test/unit_context
import gleam/erlang/atom.{type Atom, create}
import gleam/erlang/process.{
  type Name, type Pid, type Subject, kill, named, new_name, new_subject, receive,
  self, send, sleep_forever, unlink,
}
import gleam/list.{map, reverse}
import gleam/otp/actor.{Started}
import gleam/otp/static_supervisor.{OneForOne, start}
import gleam/result
import gleam/string.{concat, contains}

/// The context of the pool group: no pool before `before_all` runs.
type PoolContext {
  NoPool
  Pool(pid: Pid)
}

/// The tests and hook failures of a run, in a form that a sandbox
/// can return.
type RunSummary {
  RunSummary(
    tests: List(#(String, Status, List(#(String, String)))),
    hook_failures: List(HookFailure),
  )
}

/// The name of a process that `start_linked_crash` starts. It gets no
/// Gleam messages: `crash_setup_process` talks to it.
type Crash

pub fn tests() {
  describe("hook resources", [
    it("a pool that before_all starts lives for the tests of its group", fn() {
      // Act
      let actual_value =
        unit_context.describe("pool group", context.value(NoPool), [
          unit_context.before_all(start_pool_in_context),
          unit_context.it("uses the pool", pool_in_context_is_alive),
          unit_context.after_all(stop_pool_in_context),
        ])
        |> run_suite
        |> statuses

      // Assert
      actual_value
      |> should
      |> match_equal([#("uses the pool", Passed)])
      |> require_match("the pool from before_all should live for the test")
    }),

    it(
      "an ETS table that before_all makes lives for the tests of its group",
      fn() {
        // Act
        let actual_value =
          unit_context.describe(
            "table group",
            context.value(create("dream_test_before_all_table")),
            [
              unit_context.before_all(make_table),
              unit_context.it("uses the table", table_in_context_exists),
              unit_context.after_all(remove_table),
            ],
          )
          |> run_suite
          |> statuses

        // Assert
        actual_value
        |> should
        |> match_equal([#("uses the table", Passed)])
        |> require_match(
          "the ETS table from before_all should live for the test",
        )
      },
    ),

    it("a pool that add_before_all_suites starts lives for the tests", fn() {
      // Arrange
      let pool_name = new_name("dream_test_suite_pool")

      // Act
      let actual_value =
        runner.new([
          unit_context.describe("pool suite", context.value(pool_name), [
            unit_context.it("uses the pool", named_pool_is_alive),
          ]),
        ])
        |> add_before_all_suites(fn(_suites) { start_named_pool(pool_name) })
        |> add_after_all_suites(fn(_suites) { stop_named_pool(pool_name) })
        |> run()
        |> get_tests
        |> statuses

      // Assert
      actual_value
      |> should
      |> match_equal([#("uses the pool", Passed)])
      |> require_match(
        "the pool from before_all_suites should live for the test",
      )
    }),

    it("an add_before_all_suites hook that crashes gives SetupFailed", fn() {
      // Act
      let actual_value =
        runner.new([describe("suite", [it("a", passing_test)])])
        |> add_before_all_suites(fn(_suites) { erlang_error(boom()) })
        |> run()
        |> get_tests
        |> failures

      // Assert
      actual_value
      |> should
      |> match_equal([
        #("a", SetupFailed, [
          #("before_all_suites", "hook crashed: error:boom"),
        ]),
      ])
      |> require_match("a crash in before_all_suites should fail the tests")
    }),

    it("an add_before_each_suite hook that crashes gives SetupFailed", fn() {
      // Act
      let actual_value =
        runner.new([describe("suite", [it("a", passing_test)])])
        |> add_before_each_suite(fn(_suite) { erlang_error(boom()) })
        |> run()
        |> get_tests
        |> failures

      // Assert
      actual_value
      |> should
      |> match_equal([
        #("a", SetupFailed, [
          #("before_each_suite", "hook crashed in suite: error:boom"),
        ]),
      ])
      |> require_match("a crash in before_each_suite should fail the tests")
    }),

    it("an add_after_each_suite hook that crashes is a teardown failure", fn() {
      // Act
      let actual_value =
        runner.new([describe("suite", [it("a", passing_test)])])
        |> add_after_each_suite(fn(_suite) { erlang_error(boom()) })
        |> run()
        |> get_hook_failures

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(
          hook: AfterEachSuiteHook,
          path: ["suite"],
          message: "hook crashed in suite: error:boom",
        ),
      ])
      |> require_match(
        "a crash in after_each_suite should be a teardown failure",
      )
    }),

    it("a pool that before_each starts lives for the test body", fn() {
      // Act
      let actual_value =
        unit_context.describe("pool test", context.value(NoPool), [
          unit_context.before_each(start_pool_in_context),
          unit_context.it("uses the pool", pool_in_context_is_alive),
          unit_context.after_each(stop_pool_in_context),
        ])
        |> run_suite
        |> statuses

      // Assert
      actual_value
      |> should
      |> match_equal([#("uses the pool", Passed)])
      |> require_match("the pool from before_each should live for the body")
    }),

    it("an ETS table that before_each makes lives for the test body", fn() {
      // Act
      let actual_value =
        unit_context.describe(
          "table test",
          context.value(create("dream_test_before_each_table")),
          [
            unit_context.before_each(make_table),
            unit_context.it("uses the table", table_in_context_exists),
            unit_context.after_each(remove_table),
          ],
        )
        |> run_suite
        |> statuses

      // Assert
      actual_value
      |> should
      |> match_equal([#("uses the table", Passed)])
      |> require_match(
        "the ETS table from before_each should live for the body",
      )
    }),

    it("a before_all that never returns gives SetupFailed", fn() {
      // Act
      let actual_value =
        describe("root", [
          unit.before_all(hang),
          it("a", passing_test),
        ])
        |> run_bounded

      // Assert
      actual_value
      |> should
      |> match_equal(
        SandboxCompleted(
          RunSummary(
            tests: [
              #("a", SetupFailed, [#("before_all", "hook timed out in root")]),
            ],
            hook_failures: [],
          ),
        ),
      )
      |> require_match("a hanging before_all should time out")
    }),

    it("an after_all that never returns is a teardown failure", fn() {
      // Act
      let actual_value =
        describe("root", [
          it("a", passing_test),
          unit.after_all(hang),
        ])
        |> run_bounded

      // Assert
      actual_value
      |> should
      |> match_equal(
        SandboxCompleted(
          RunSummary(tests: [#("a", Passed, [])], hook_failures: [
            TeardownFailed(
              hook: AfterAllHook,
              path: ["root"],
              message: "hook timed out in root",
            ),
          ]),
        ),
      )
      |> require_match("a hanging after_all should be a teardown failure")
    }),

    it(
      "an add_before_all_suites hook that never returns gives SetupFailed",
      fn() {
        // Act
        let actual_value =
          runner.new([describe("suite", [it("a", passing_test)])])
          |> add_before_all_suites(fn(_suites) { hang() })
          |> run_builder_bounded

        // Assert
        actual_value
        |> should
        |> match_equal(
          SandboxCompleted(
            RunSummary(
              tests: [
                #("a", SetupFailed, [#("before_all_suites", "hook timed out")]),
              ],
              hook_failures: [],
            ),
          ),
        )
        |> require_match("a hanging before_all_suites should time out")
      },
    ),

    it(
      "an add_after_all_suites hook that never returns is a teardown failure",
      fn() {
        // Act
        let actual_value =
          runner.new([describe("suite", [it("a", passing_test)])])
          |> add_after_all_suites(fn(_suites) { hang() })
          |> run_builder_bounded

        // Assert
        actual_value
        |> should
        |> match_equal(
          SandboxCompleted(
            RunSummary(tests: [#("a", Passed, [])], hook_failures: [
              TeardownFailed(
                hook: AfterAllSuitesHook,
                path: [],
                message: "hook timed out",
              ),
            ]),
          ),
        )
        |> require_match(
          "a hanging after_all_suites should be a teardown failure",
        )
      },
    ),

    it(
      "an add_before_each_suite hook that never returns gives SetupFailed",
      fn() {
        // Act
        let actual_value =
          runner.new([describe("suite", [it("a", passing_test)])])
          |> add_before_each_suite(fn(_suite) { hang() })
          |> run_builder_bounded

        // Assert
        actual_value
        |> should
        |> match_equal(
          SandboxCompleted(
            RunSummary(
              tests: [
                #("a", SetupFailed, [
                  #("before_each_suite", "hook timed out in suite"),
                ]),
              ],
              hook_failures: [],
            ),
          ),
        )
        |> require_match("a hanging before_each_suite should time out")
      },
    ),

    it(
      "an add_after_each_suite hook that never returns is a teardown failure",
      fn() {
        // Act
        let actual_value =
          runner.new([describe("suite", [it("a", passing_test)])])
          |> add_after_each_suite(fn(_suite) { hang() })
          |> run_builder_bounded

        // Assert
        actual_value
        |> should
        |> match_equal(
          SandboxCompleted(
            RunSummary(tests: [#("a", Passed, [])], hook_failures: [
              TeardownFailed(
                hook: AfterEachSuiteHook,
                path: ["suite"],
                message: "hook timed out in suite",
              ),
            ]),
          ),
        )
        |> require_match(
          "a hanging after_each_suite should be a teardown failure",
        )
      },
    ),

    it("a body that times out still runs after_each with its context", fn() {
      // Arrange
      let reports = new_subject()

      // Act
      let actual_value =
        unit_context.describe("root", context.value("start"), [
          unit_context.before_each(fn(_context) { Ok("set up") }),
          unit_context.it("hangs", fn(_context) {
            // Act
            let outcome = hang()

            // Assert
            outcome
          }),
          unit_context.after_each(fn(context) {
            send(reports, context)
            Ok(Nil)
          }),
        ])
        |> run_bounded
        |> result_and_report(reports)

      // Assert
      actual_value
      |> should
      |> match_equal(#(
        SandboxCompleted(
          RunSummary(
            tests: [#("hangs", TimedOut, [#("timeout", "test timed out")])],
            hook_failures: [],
          ),
        ),
        Ok("set up"),
      ))
      |> require_match("after_each should run after a body that timed out")
    }),

    it("a test process that is killed still runs after_each", fn() {
      // Arrange
      let reports = new_subject()

      // Act
      let actual_value =
        unit_context.describe("root", context.value("start"), [
          unit_context.before_each(fn(_context) { Ok("set up") }),
          unit_context.it("kills itself", fn(_context) {
            // Act
            let outcome = kill_self()

            // Assert
            outcome
          }),
          unit_context.after_each(fn(context) {
            send(reports, context)
            Ok(Nil)
          }),
        ])
        |> run_bounded
        |> result_and_report(reports)

      // Assert
      actual_value
      |> should
      |> match_equal(#(
        SandboxCompleted(
          RunSummary(
            tests: [
              #("kills itself", Failed, [
                #("crash", "worker crashed in root: killed"),
              ]),
            ],
            hook_failures: [],
          ),
        ),
        Ok("set up"),
      ))
      |> require_match("after_each should run after the test process died")
    }),

    it("a before_all that kills its process stops its group only", fn() {
      // Act
      let actual_value =
        runner.new([
          describe("first", [
            unit.before_all(fn() { kill_self() }),
            it("a", passing_test),
          ]),
          describe("second", [it("b", passing_test)]),
        ])
        |> run_builder_bounded

      // Assert
      actual_value
      |> should
      |> match_equal(
        SandboxCompleted(
          RunSummary(
            tests: [
              #("a", SetupFailed, [
                #(
                  "before_all",
                  "not run: the setup from before_all in \"first\" stopped (killed)",
                ),
              ]),
              #("b", Passed, []),
            ],
            hook_failures: [
              SetupStopped(
                setup: BeforeAllHook,
                path: ["first"],
                reason: "killed",
                not_run: [["first", "a"]],
              ),
            ],
          ),
        ),
      )
      |> require_match("a killed before_all process should stop its setup")
    }),

    it(
      "after the first before_all kills its process, no other setup hook runs",
      fn() {
        // Arrange
        let reports = new_subject()

        // Act
        let actual_value =
          describe("root", [
            unit.before_all(fn() { kill_self() }),
            unit.before_all(fn() {
              send(reports, "second before_all ran")
              Ok(Nil)
            }),
            it("a", passing_test),
            group("inner", [
              unit.before_all(fn() {
                send(reports, "inner before_all ran")
                Ok(Nil)
              }),
              it("b", passing_test),
            ]),
            unit.after_all(fn() {
              send(reports, "after_all ran")
              Ok(Nil)
            }),
          ])
          |> run_bounded
          |> result_and_report(reports)

        // Assert
        actual_value
        |> should
        |> match_equal(#(
          SandboxCompleted(
            RunSummary(
              tests: [
                #("a", SetupFailed, [
                  #(
                    "before_all",
                    "not run: the setup from before_all in \"root\" stopped (killed)",
                  ),
                ]),
                #("b", SetupFailed, [
                  #(
                    "before_all",
                    "not run: the setup from before_all in \"root\" stopped (killed)",
                  ),
                ]),
              ],
              hook_failures: [
                SetupStopped(
                  setup: BeforeAllHook,
                  path: ["root"],
                  reason: "killed",
                  not_run: [["root", "a"], ["root", "inner", "b"]],
                ),
              ],
            ),
          ),
          Ok("after_all ran"),
        ))
        |> require_match("only after_all should run after the setup stopped")
      },
    ),

    it("a before_all process that dies during the tests is reported", fn() {
      // Arrange
      let crash = new_crash()
      let reports = new_subject()
      // Act
      let observed_value =
        describe("root", [
          unit.before_all(fn() {
            start_linked_crash(crash)
            Ok(Nil)
          }),
          it("a", fn() {
            // Act
            crash_setup_process(crash)

            // Assert
            Ok(AssertionOk)
          }),
          unit.after_all(fn() {
            send(reports, "after_all ran")
            Ok(Nil)
          }),
        ])
        |> run_bounded
        |> result_and_report(reports)
      // Assert
      observed_value
      |> should
      |> match_equal(#(
        SandboxCompleted(
          RunSummary(tests: [#("a", Passed, [])], hook_failures: [
            SetupStopped(
              setup: BeforeAllHook,
              path: ["root"],
              reason: "Boom",
              not_run: [],
            ),
          ]),
        ),
        Ok("after_all ran"),
      ))
      |> require_match("the death of the before_all process should be reported")
    }),

    it("a stopped before_all setup without after_all is reported", fn() {
      // Arrange
      let crash = new_crash()
      // Act
      let observed_value =
        describe("root", [
          unit.before_all(fn() {
            start_linked_crash(crash)
            Ok(Nil)
          }),
          it("a", fn() {
            // Act
            crash_setup_process(crash)

            // Assert
            Ok(AssertionOk)
          }),
        ])
        |> run_bounded
      // Assert
      observed_value
      |> should
      |> match_equal(
        SandboxCompleted(
          RunSummary(tests: [#("a", Passed, [])], hook_failures: [
            SetupStopped(
              setup: BeforeAllHook,
              path: ["root"],
              reason: "Boom",
              not_run: [],
            ),
          ]),
        ),
      )
      |> require_match("a stopped setup should be reported without after_all")
    }),

    it(
      "the tests that have not started in a group whose setup stopped are not run",
      fn() {
        // Arrange
        let crash = new_crash()
        let reports = new_subject()
        // Act
        let observed_value =
          runner.new([
            describe("root", [
              unit.before_all(fn() {
                start_linked_crash(crash)
                Ok(Nil)
              }),
              it("a", fn() {
                // Act
                crash_setup_process(crash)

                // Assert
                Ok(AssertionOk)
              }),
              it("b", fn() {
                // Act
                send(reports, "b ran")

                // Assert
                Ok(AssertionOk)
              }),
              unit.after_all(fn() {
                send(reports, "after_all ran")
                Ok(Nil)
              }),
            ]),
          ])
          |> set_max_concurrency(1)
          |> run_builder_bounded
          |> result_and_report(reports)
        // Assert
        observed_value
        |> should
        |> match_equal(#(
          SandboxCompleted(
            RunSummary(
              tests: [
                #("a", Passed, []),
                #("b", SetupFailed, [
                  #(
                    "before_all",
                    "not run: the setup from before_all in \"root\" stopped (Boom)",
                  ),
                ]),
              ],
              hook_failures: [
                SetupStopped(
                  setup: BeforeAllHook,
                  path: ["root"],
                  reason: "Boom",
                  not_run: [["root", "b"]],
                ),
              ],
            ),
          ),
          Ok("after_all ran"),
        ))
        |> require_match("b should not run after the setup stopped")
      },
    ),

    it("every group after a stopped setup gives SetupFailed", fn() {
      // Arrange
      let crash = new_crash()
      // Act
      let observed_value =
        runner.new([
          describe("root", [
            unit.before_all(fn() {
              start_linked_crash(crash)
              Ok(Nil)
            }),
            it("a", fn() {
              // Act
              crash_setup_process(crash)

              // Assert
              Ok(AssertionOk)
            }),
            group("first", [it("c", passing_test)]),
            group("second", [it("d", passing_test)]),
          ]),
        ])
        |> run_builder_bounded
      // Assert
      observed_value
      |> should
      |> match_equal(
        SandboxCompleted(
          RunSummary(
            tests: [
              #("a", Passed, []),
              #("c", SetupFailed, [
                #(
                  "before_all",
                  "not run: the setup from before_all in \"root\" stopped (Boom)",
                ),
              ]),
              #("d", SetupFailed, [
                #(
                  "before_all",
                  "not run: the setup from before_all in \"root\" stopped (Boom)",
                ),
              ]),
            ],
            hook_failures: [
              SetupStopped(
                setup: BeforeAllHook,
                path: ["root"],
                reason: "Boom",
                not_run: [["root", "first", "c"], ["root", "second", "d"]],
              ),
            ],
          ),
        ),
      )
      |> require_match("no group should start after the setup stopped")
    }),

    it("a group under a stopped setup does not run its before_all", fn() {
      // Arrange
      let crash = new_crash()
      let reports = new_subject()
      // Act
      let observed_value =
        runner.new([
          describe("root", [
            unit.before_all(fn() {
              start_linked_crash(crash)
              Ok(Nil)
            }),
            it("a", fn() {
              // Act
              crash_setup_process(crash)

              // Assert
              Ok(AssertionOk)
            }),
            group("inner", [
              unit.before_all(fn() {
                send(reports, "inner before_all ran")
                Ok(Nil)
              }),
              it("c", passing_test),
            ]),
          ]),
        ])
        |> set_max_concurrency(1)
        |> run_builder_bounded
        |> result_and_report(reports)
      // Assert
      observed_value
      |> should
      |> match_equal(#(
        SandboxCompleted(
          RunSummary(
            tests: [
              #("a", Passed, []),
              #("c", SetupFailed, [
                #(
                  "before_all",
                  "not run: the setup from before_all in \"root\" stopped (Boom)",
                ),
              ]),
            ],
            hook_failures: [
              SetupStopped(
                setup: BeforeAllHook,
                path: ["root"],
                reason: "Boom",
                not_run: [["root", "inner", "c"]],
              ),
            ],
          ),
        ),
        Error(Nil),
      ))
      |> require_match("the inner group should not start under a stopped setup")
    }),

    it("a before_each that never returns gives SetupFailed", fn() {
      // Act
      let actual_value =
        describe("root", [
          unit.before_each(hang),
          it("a", passing_test),
        ])
        |> run_bounded

      // Assert
      actual_value
      |> should
      |> match_equal(
        SandboxCompleted(
          RunSummary(
            tests: [
              #("a", SetupFailed, [#("before_each", "hook timed out in root")]),
            ],
            hook_failures: [],
          ),
        ),
      )
      |> require_match("a hanging before_each should time out")
    }),

    it("an after_each that kills its process is a teardown failure", fn() {
      // Act
      let actual_value =
        describe("root", [
          it("a", passing_test),
          unit.after_each(fn() { kill_self() }),
        ])
        |> run_bounded

      // Assert
      actual_value
      |> should
      |> match_equal(
        SandboxCompleted(
          RunSummary(tests: [#("a", Passed, [])], hook_failures: [
            TeardownFailed(
              hook: AfterEachHook,
              path: ["root", "a"],
              message: "hook crashed in root: killed",
            ),
          ]),
        ),
      )
      |> require_match("a killed after_each process should be reported")
    }),

    it("an after_all that crashes is a teardown failure", fn() {
      // Act
      let actual_value =
        describe("root", [
          it("a", passing_test),
          unit.after_all(fn() { erlang_error(boom()) }),
        ])
        |> run_bounded

      // Assert
      actual_value
      |> should
      |> match_equal(
        SandboxCompleted(
          RunSummary(tests: [#("a", Passed, [])], hook_failures: [
            TeardownFailed(
              hook: AfterAllHook,
              path: ["root"],
              message: "hook crashed in root: error:boom",
            ),
          ]),
        ),
      )
      |> require_match("a crashing after_all should be a teardown failure")
    }),

    it("an after_all that kills its process is a teardown failure", fn() {
      // Act
      let actual_value =
        describe("root", [
          it("a", passing_test),
          unit.after_all(fn() { kill_self() }),
        ])
        |> run_bounded

      // Assert
      actual_value
      |> should
      |> match_equal(
        SandboxCompleted(
          RunSummary(tests: [#("a", Passed, [])], hook_failures: [
            TeardownFailed(
              hook: AfterAllHook,
              path: ["root"],
              message: "hook crashed in root: killed",
            ),
          ]),
        ),
      )
      |> require_match("a killed after_all process should be reported")
    }),

    it("the last progress line counts a stopped setup as stopped", fn() {
      // Arrange
      let writes = new_subject()
      let _report =
        runner.new([describe("suite", [it("a", passing_test)])])
        |> add_before_all_suites(fn(_suites) { kill_self() })
        |> set_progress_reporter(progress.new())
        |> output(
          Output(out: fn(text) { send(writes, text) }, error: fn(_text) { Nil }),
        )
        |> run()
      let text = concat(drain(writes, []))

      // Act
      let actual_value = #(
        contains(text, " done, 1 setup stopped "),
        contains(text, "teardown failed"),
      )

      // Assert
      actual_value
      |> should
      |> match_equal(#(True, False))
      |> require_match("expected done, 1 setup stopped")
    }),

    it(
      "an add_before_all_suites hook that kills its process stops the run setup",
      fn() {
        // Arrange
        let reports = new_subject()

        // Act
        let actual_value =
          runner.new([describe("suite", [it("a", passing_test)])])
          |> add_before_all_suites(fn(_suites) { kill_self() })
          |> add_after_all_suites(fn(_suites) {
            send(reports, "after_all_suites ran")
            Ok(Nil)
          })
          |> run_builder_bounded
          |> result_and_report(reports)

        // Assert
        actual_value
        |> should
        |> match_equal(#(
          SandboxCompleted(
            RunSummary(
              tests: [
                #("a", SetupFailed, [
                  #(
                    "before_all_suites",
                    "not run: the setup from before_all_suites stopped (killed)",
                  ),
                ]),
              ],
              hook_failures: [
                SetupStopped(
                  setup: BeforeAllSuitesHook,
                  path: [],
                  reason: "killed",
                  not_run: [["suite", "a"]],
                ),
              ],
            ),
          ),
          Ok("after_all_suites ran"),
        ))
        |> require_match("a killed before_all_suites process should stop it")
      },
    ),

    it(
      "an add_before_each_suite hook that kills its process stops the setup of its suite",
      fn() {
        // Arrange
        let reports = new_subject()

        // Act
        let actual_value =
          runner.new([describe("suite", [it("a", passing_test)])])
          |> add_before_each_suite(fn(_suite) { kill_self() })
          |> add_after_each_suite(fn(_suite) {
            send(reports, "after_each_suite ran")
            Ok(Nil)
          })
          |> run_builder_bounded
          |> result_and_report(reports)

        // Assert
        actual_value
        |> should
        |> match_equal(#(
          SandboxCompleted(
            RunSummary(
              tests: [
                #("a", SetupFailed, [
                  #(
                    "before_each_suite",
                    "not run: the setup from before_each_suite in \"suite\" stopped (killed)",
                  ),
                ]),
              ],
              hook_failures: [
                SetupStopped(
                  setup: BeforeEachSuiteHook,
                  path: ["suite"],
                  reason: "killed",
                  not_run: [["suite", "a"]],
                ),
              ],
            ),
          ),
          Ok("after_each_suite ran"),
        ))
        |> require_match("a killed before_each_suite process should stop it")
      },
    ),

    it(
      "an add_after_each_suite hook that kills its process is a teardown failure",
      fn() {
        // Act
        let actual_value =
          runner.new([describe("suite", [it("a", passing_test)])])
          |> add_after_each_suite(fn(_suite) { kill_self() })
          |> run_builder_bounded

        // Assert
        actual_value
        |> should
        |> match_equal(
          SandboxCompleted(
            RunSummary(tests: [#("a", Passed, [])], hook_failures: [
              TeardownFailed(
                hook: AfterEachSuiteHook,
                path: ["suite"],
                message: "hook crashed in suite: killed",
              ),
            ]),
          ),
        )
        |> require_match("a killed after_each_suite process should be reported")
      },
    ),

    it(
      "an add_before_all_suites process that dies during the run is reported",
      fn() {
        // Arrange
        let crash = new_crash()
        // Act
        let observed_value =
          runner.new([
            describe("suite", [
              it("a", fn() {
                // Act
                crash_setup_process(crash)

                // Assert
                Ok(AssertionOk)
              }),
            ]),
          ])
          |> add_before_all_suites(fn(_suites) {
            start_linked_crash(crash)
            Ok(Nil)
          })
          |> run_builder_bounded
        // Assert
        observed_value
        |> should
        |> match_equal(
          SandboxCompleted(
            RunSummary(tests: [#("a", Passed, [])], hook_failures: [
              SetupStopped(
                setup: BeforeAllSuitesHook,
                path: [],
                reason: "Boom",
                not_run: [],
              ),
            ]),
          ),
        )
        |> require_match(
          "the death of the before_all_suites process should be reported",
        )
      },
    ),

    it(
      "the suites that have not started after the run setup stopped are not run",
      fn() {
        // Arrange
        let crash = new_crash()
        let reports = new_subject()
        // Act
        let observed_value =
          runner.new([
            describe("first", [
              it("a", fn() {
                // Act
                crash_setup_process(crash)

                // Assert
                Ok(AssertionOk)
              }),
            ]),
            describe("second", [
              it("b", fn() {
                // Act
                send(reports, "b ran")

                // Assert
                Ok(AssertionOk)
              }),
            ]),
          ])
          |> add_before_all_suites(fn(_suites) {
            start_linked_crash(crash)
            Ok(Nil)
          })
          |> add_after_all_suites(fn(_suites) {
            send(reports, "after_all_suites ran")
            Ok(Nil)
          })
          |> run_builder_bounded
          |> result_and_report(reports)
        // Assert
        observed_value
        |> should
        |> match_equal(#(
          SandboxCompleted(
            RunSummary(
              tests: [
                #("a", Passed, []),
                #("b", SetupFailed, [
                  #(
                    "before_all_suites",
                    "not run: the setup from before_all_suites stopped (Boom)",
                  ),
                ]),
              ],
              hook_failures: [
                SetupStopped(
                  setup: BeforeAllSuitesHook,
                  path: [],
                  reason: "Boom",
                  not_run: [["second", "b"]],
                ),
              ],
            ),
          ),
          Ok("after_all_suites ran"),
        ))
        |> require_match(
          "the second suite should not run after the run setup stopped",
        )
      },
    ),

    it("a suite's stopped setup without add_after_each_suite is reported", fn() {
      // Arrange
      let crash = new_crash()
      // Act
      let observed_value =
        runner.new([
          describe("suite", [
            it("a", fn() {
              // Act
              crash_setup_process(crash)

              // Assert
              Ok(AssertionOk)
            }),
          ]),
        ])
        |> add_before_each_suite(fn(_suite) {
          start_linked_crash(crash)
          Ok(Nil)
        })
        |> run_builder_bounded
      // Assert
      observed_value
      |> should
      |> match_equal(
        SandboxCompleted(
          RunSummary(tests: [#("a", Passed, [])], hook_failures: [
            SetupStopped(
              setup: BeforeEachSuiteHook,
              path: ["suite"],
              reason: "Boom",
              not_run: [],
            ),
          ]),
        ),
      )
      |> require_match("a suite's stopped setup should be reported")
    }),

    it(
      "a suite's stopped setup runs add_after_each_suite in a new process",
      fn() {
        // Arrange
        let crash = new_crash()
        let reports = new_subject()
        // Act
        let observed_value =
          runner.new([
            describe("suite", [
              it("a", fn() {
                // Act
                crash_setup_process(crash)

                // Assert
                Ok(AssertionOk)
              }),
            ]),
          ])
          |> add_before_each_suite(fn(_suite) {
            start_linked_crash(crash)
            Ok(Nil)
          })
          |> add_after_each_suite(fn(_suite) {
            send(reports, "after_each_suite ran")
            Ok(Nil)
          })
          |> run_builder_bounded
          |> result_and_report(reports)
        // Assert
        observed_value
        |> should
        |> match_equal(#(
          SandboxCompleted(
            RunSummary(tests: [#("a", Passed, [])], hook_failures: [
              SetupStopped(
                setup: BeforeEachSuiteHook,
                path: ["suite"],
                reason: "Boom",
                not_run: [],
              ),
            ]),
          ),
          Ok("after_each_suite ran"),
        ))
        |> require_match("after_each_suite should run after the setup stopped")
      },
    ),

    it(
      "the tests that have not started in the suite of a stopped run setup are not run",
      fn() {
        // Arrange
        let crash = new_crash()
        let reports = new_subject()
        // Act
        let observed_value =
          runner.new([
            describe("suite", [
              it("a", fn() {
                // Act
                crash_setup_process(crash)

                // Assert
                Ok(AssertionOk)
              }),
              it("b", fn() {
                // Act
                send(reports, "b ran")

                // Assert
                Ok(AssertionOk)
              }),
            ]),
          ])
          |> set_max_concurrency(1)
          |> add_before_all_suites(fn(_suites) {
            start_linked_crash(crash)
            Ok(Nil)
          })
          |> run_builder_bounded
          |> result_and_report(reports)
        // Assert
        observed_value
        |> should
        |> match_equal(#(
          SandboxCompleted(
            RunSummary(
              tests: [
                #("a", Passed, []),
                #("b", SetupFailed, [
                  #(
                    "before_all_suites",
                    "not run: the setup from before_all_suites stopped (Boom)",
                  ),
                ]),
              ],
              hook_failures: [
                SetupStopped(
                  setup: BeforeAllSuitesHook,
                  path: [],
                  reason: "Boom",
                  not_run: [["suite", "b"]],
                ),
              ],
            ),
          ),
          Error(Nil),
        ))
        |> require_match("b should not run after the run setup stopped")
      },
    ),

    it(
      "a group in the suite of a stopped run setup does not run its before_all",
      fn() {
        // Arrange
        let crash = new_crash()
        let reports = new_subject()
        // Act
        let observed_value =
          runner.new([
            describe("suite", [
              it("a", fn() {
                // Act
                crash_setup_process(crash)

                // Assert
                Ok(AssertionOk)
              }),
              group("inner", [
                unit.before_all(fn() {
                  send(reports, "inner before_all ran")
                  Ok(Nil)
                }),
                it("c", passing_test),
              ]),
            ]),
          ])
          |> add_before_all_suites(fn(_suites) {
            start_linked_crash(crash)
            Ok(Nil)
          })
          |> run_builder_bounded
          |> result_and_report(reports)
        // Assert
        observed_value
        |> should
        |> match_equal(#(
          SandboxCompleted(
            RunSummary(
              tests: [
                #("a", Passed, []),
                #("c", SetupFailed, [
                  #(
                    "before_all_suites",
                    "not run: the setup from before_all_suites stopped (Boom)",
                  ),
                ]),
              ],
              hook_failures: [
                SetupStopped(
                  setup: BeforeAllSuitesHook,
                  path: [],
                  reason: "Boom",
                  not_run: [["suite", "inner", "c"]],
                ),
              ],
            ),
          ),
          Error(Nil),
        ))
        |> require_match(
          "the inner group should not start after the run setup stopped",
        )
      },
    ),

    it(
      "the tests that have not started after the suite's setup stopped are not run",
      fn() {
        // Arrange
        let crash = new_crash()
        let reports = new_subject()
        // Act
        let observed_value =
          runner.new([
            describe("suite", [
              it("a", fn() {
                // Act
                crash_setup_process(crash)

                // Assert
                Ok(AssertionOk)
              }),
              it("b", fn() {
                // Act
                send(reports, "b ran")

                // Assert
                Ok(AssertionOk)
              }),
            ]),
          ])
          |> set_max_concurrency(1)
          |> add_before_each_suite(fn(_suite) {
            start_linked_crash(crash)
            Ok(Nil)
          })
          |> run_builder_bounded
          |> result_and_report(reports)
        // Assert
        observed_value
        |> should
        |> match_equal(#(
          SandboxCompleted(
            RunSummary(
              tests: [
                #("a", Passed, []),
                #("b", SetupFailed, [
                  #(
                    "before_each_suite",
                    "not run: the setup from before_each_suite in \"suite\" stopped (Boom)",
                  ),
                ]),
              ],
              hook_failures: [
                SetupStopped(
                  setup: BeforeEachSuiteHook,
                  path: ["suite"],
                  reason: "Boom",
                  not_run: [["suite", "b"]],
                ),
              ],
            ),
          ),
          Error(Nil),
        ))
        |> require_match("b should not run after the suite's setup stopped")
      },
    ),

    it("the run setup is the outermost stopped setup", fn() {
      // Arrange
      let run_crash = new_crash()
      let suite_crash = new_crash()
      // Act
      let observed_value =
        runner.new([
          describe("suite", [
            it("a", fn() {
              crash_setup_process(suite_crash)

              // Act
              crash_setup_process(run_crash)

              // Assert
              Ok(AssertionOk)
            }),
            it("b", passing_test),
          ]),
        ])
        |> set_max_concurrency(1)
        |> add_before_all_suites(fn(_suites) {
          start_linked_crash(run_crash)
          Ok(Nil)
        })
        |> add_before_each_suite(fn(_suite) {
          start_linked_crash(suite_crash)
          Ok(Nil)
        })
        |> run_builder_bounded
      // Assert
      observed_value
      |> should
      |> match_equal(
        SandboxCompleted(
          RunSummary(
            tests: [
              #("a", Passed, []),
              #("b", SetupFailed, [
                #(
                  "before_all_suites",
                  "not run: the setup from before_all_suites stopped (Boom)",
                ),
              ]),
            ],
            hook_failures: [
              SetupStopped(
                setup: BeforeEachSuiteHook,
                path: ["suite"],
                reason: "Boom",
                not_run: [],
              ),
              SetupStopped(
                setup: BeforeAllSuitesHook,
                path: [],
                reason: "Boom",
                not_run: [["suite", "b"]],
              ),
            ],
          ),
        ),
      )
      |> require_match("b should fail with the loss of the run scope")
    }),

    it("an add_after_all_suites hook that crashes is a teardown failure", fn() {
      // Act
      let actual_value =
        runner.new([describe("suite", [it("a", passing_test)])])
        |> add_after_all_suites(fn(_suites) { erlang_error(boom()) })
        |> run()
        |> get_hook_failures

      // Assert
      actual_value
      |> should
      |> match_equal([
        TeardownFailed(
          hook: AfterAllSuitesHook,
          path: [],
          message: "hook crashed: error:boom",
        ),
      ])
      |> require_match(
        "a crash in after_all_suites should be a teardown failure",
      )
    }),
  ])
}

@external(erlang, "dream_test_hook_resource_test_ffi", "new_named_table")
fn new_named_table(name: Atom) -> Nil

@external(erlang, "dream_test_hook_resource_test_ffi", "delete_table")
fn delete_table(name: Atom) -> Nil

@external(erlang, "erlang", "error")
fn erlang_error(reason: Atom) -> a

fn boom() -> Atom {
  create("boom")
}

/// Start a pool the way a user does: a supervisor that links to the caller
/// and traps exits, so it stops when the caller stops.
fn start_pool() -> Result(Pid, String) {
  case
    static_supervisor.new(OneForOne)
    |> start
  {
    Ok(Started(pid: pid, data: _supervisor)) -> Ok(pid)
    Error(reason) -> Error(format_start_error(reason))
  }
}

fn start_pool_in_context(_context: PoolContext) -> Result(PoolContext, String) {
  case start_pool() {
    Ok(pid) -> Ok(Pool(pid))
    Error(message) -> Error(message)
  }
}

fn stop_pool_in_context(context: PoolContext) -> Result(Nil, String) {
  case context {
    NoPool -> Error("no pool to stop")
    Pool(pid) -> {
      unlink(pid)
      kill(pid)
      Ok(Nil)
    }
  }
}

/// The pool is alive, and so is the process that it links to: the process
/// of the hook that started it. A pool whose hook process had stopped
/// would have no live link, so the check needs no wait.
fn pool_in_context_is_alive(
  context: PoolContext,
) -> Result(AssertionResult, String) {
  // Act
  let observed = case context {
    NoPool -> Error("before_all gave no pool")
    Pool(pid) -> Ok(links_alive(pid))
  }
  // Assert
  observed
  |> should
  |> match_equal(Ok(True))
  |> require_match("the pool and the process of its hook should be alive")
}

fn start_named_pool(name: Name(Nil)) -> Result(Nil, String) {
  case start_pool() {
    Ok(pid) -> register(pid, name)
    Error(message) -> Error(message)
  }
}

fn register(pid: Pid, name: Name(Nil)) -> Result(Nil, String) {
  case process.register(pid, name) {
    Ok(Nil) -> Ok(Nil)
    Error(Nil) -> Error("the pool name is taken")
  }
}

fn stop_named_pool(name: Name(Nil)) -> Result(Nil, String) {
  case named(name) {
    Ok(pid) -> {
      unlink(pid)
      kill(pid)
      Ok(Nil)
    }
    Error(Nil) -> Error("no pool to stop")
  }
}

fn named_pool_is_alive(name: Name(Nil)) -> Result(AssertionResult, String) {
  // Act
  let actual_value =
    named(name)
    |> result.map(links_alive)

  // Assert
  actual_value
  |> should
  |> match_equal(Ok(True))
  |> require_match("the pool and the process of its hook should be alive")
}

fn make_table(name: Atom) -> Result(Atom, String) {
  new_named_table(name)
  Ok(name)
}

fn remove_table(name: Atom) -> Result(Nil, String) {
  delete_table(name)
  Ok(Nil)
}

/// The table exists and the process that owns it is alive, so the table
/// lives on; the check needs no wait.
fn table_in_context_exists(name: Atom) -> Result(AssertionResult, String) {
  // Act
  let actual_value = table_setup_process_alive(name)

  // Assert
  actual_value
  |> should
  |> match_equal(True)
  |> require_match("the ETS table and its setup process should exist")
}

/// True when the process is alive, it links to at least one process, and
/// every process that it links to is alive.
@external(erlang, "dream_test_hook_resource_test_ffi", "links_alive")
fn links_alive(pid: Pid) -> Bool

/// True when the named table exists and the process that owns it is alive.
@external(erlang, "dream_test_hook_resource_test_ffi", "table_setup_process_alive")
fn table_setup_process_alive(name: Atom) -> Bool

fn hang() -> a {
  sleep_forever()
  hang()
}

fn kill_self() -> a {
  kill(self())
  hang()
}

fn new_crash() -> Name(Crash) {
  new_name("dream_test_crash")
}

/// Start a process that links to the caller and waits under `name`. The
/// caller is the setup process of a setup, so the setup stops when the process
/// exits.
@external(erlang, "dream_test_hook_resource_test_ffi", "start_linked_crash")
fn start_linked_crash(name: Name(Crash)) -> Nil

/// Make the process under `name` exit with reason `boom`, then wait until
/// the setup process that started it has exited. A test calls this while it runs,
/// so the setup stops during that test, after the test started and before
/// the test ends.
@external(erlang, "dream_test_hook_resource_test_ffi", "crash_setup_process")
fn crash_setup_process(name: Name(Crash)) -> Nil

/// Run a builder with a 50ms default timeout in a sandbox of 2 seconds, so
/// a hook that never returns fails the test instead of the whole run.
fn run_builder_bounded(builder: RunBuilder) -> SandboxResult(RunSummary) {
  run_isolated(
    SandboxConfig(timeout_ms: 2000, show_crash_reports: False),
    run_with_short_timeout,
    builder,
  )
}

fn run_bounded(suite: TestSuite) -> SandboxResult(RunSummary) {
  run_builder_bounded(runner.new([suite]))
}

fn run_with_short_timeout(builder: RunBuilder) -> RunSummary {
  let report =
    builder
    |> set_default_timeout_ms(50)
    |> silent()
    |> run()
  RunSummary(
    tests: failures(get_tests(report)),
    hook_failures: get_hook_failures(report),
  )
}

/// The result of a run and the first report that a hook sent, or
/// `Error(Nil)` when no hook sent one.
fn result_and_report(
  result: SandboxResult(RunSummary),
  reports: Subject(report),
) -> #(SandboxResult(RunSummary), Result(report, Nil)) {
  #(result, receive(reports, 0))
}

fn passing_test() -> Result(AssertionResult, String) {
  // Act
  let outcome = AssertionOk

  // Assert
  Ok(outcome)
}

fn run_suite(suite: TestSuite) -> List(TestResult) {
  runner.new([suite])
  |> run()
  |> get_tests
}

fn statuses(results: List(TestResult)) -> List(#(String, Status)) {
  map(results, fn(result) { #(result.name, result.status) })
}

fn failures(
  results: List(TestResult),
) -> List(#(String, Status, List(#(String, String)))) {
  map(results, fn(result) {
    #(
      result.name,
      result.status,
      map(result.failures, fn(failure) {
        let AssertionFailure(operator: operator, message: message, payload: _) =
          failure
        #(operator, message)
      }),
    )
  })
}

/// Every text in the mailbox of `writes`, in order.
fn drain(writes: Subject(String), texts_rev: List(String)) -> List(String) {
  case receive(writes, 0) {
    Ok(text) -> drain(writes, [text, ..texts_rev])
    Error(Nil) -> reverse(texts_rev)
  }
}
