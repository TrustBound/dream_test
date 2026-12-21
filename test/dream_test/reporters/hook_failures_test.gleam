import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/hook_failures.{format, format_in_color}
import dream_test/types.{
  AfterAllHook, AfterAllSuitesHook, AfterEachHook, BeforeAllHook,
  BeforeAllSuitesHook, SetupStopped, TeardownFailed,
}
import dream_test/unit.{describe, it}
import fixtures/test_results.{cleanup_failure}

pub fn tests() {
  describe("dream_test/reporters/hook_failures", [
    it("format gives no text when no teardown failed", fn() {
      // Act
      let actual_value = format([])

      // Assert
      actual_value
      |> should
      |> match_equal("")
      |> require_match("no hook failures should give no text")
    }),

    it("format gives a header, the hook and scope, and the message", fn() {
      // Act
      let actual_value = format([cleanup_failure()])

      // Assert
      actual_value
      |> should
      |> match_equal(
        "Setup and teardown failures:\n  after_all in root\n    no cleanup\n",
      )
      |> require_match("each failure should show its hook, scope and message")
    }),

    it("format shows a hook of the whole run without a scope", fn() {
      // Act
      let actual_value =
        format([
          TeardownFailed(
            hook: AfterAllSuitesHook,
            path: [],
            message: "pool still running",
          ),
        ])

      // Assert
      actual_value
      |> should
      |> match_equal(
        "Setup and teardown failures:\n  after_all_suites\n    pool still running\n",
      )
      |> require_match("a run-level hook should have no scope")
    }),

    it("format puts each line of a message under its first line", fn() {
      // Act
      let actual_value =
        format([
          TeardownFailed(
            hook: AfterAllHook,
            path: ["root"],
            message: "pool still running\n  worker 1\r\n\n  worker 2",
          ),
        ])

      // Assert
      actual_value
      |> should
      |> match_equal(
        "Setup and teardown failures:\n"
        <> "  after_all in root\n"
        <> "    pool still running\n"
        <> "      worker 1\n"
        <> "\n"
        <> "      worker 2\n",
      )
      |> require_match("each line of the message should keep the indent")
    }),

    it("format shows a stopped setup without a list when all tests ran", fn() {
      // Act
      let actual_value =
        format([
          SetupStopped(
            setup: BeforeAllHook,
            path: ["root", "pool"],
            reason: "Boom",
            not_run: [],
          ),
        ])

      // Assert
      actual_value
      |> should
      |> match_equal(
        "Setup and teardown failures:\n  before_all in \"root > pool\" stopped: the process that keeps its setup alive exited with Boom.\n",
      )
      |> require_match("a stopped setup should name its setup hook and reason")
    }),

    it("format lists the tests that a stopped setup did not run", fn() {
      // Act
      let actual_value =
        format([
          SetupStopped(
            setup: BeforeAllHook,
            path: ["root"],
            reason: "Boom",
            not_run: [["root", "b"], ["root", "c"]],
          ),
        ])

      // Assert
      actual_value
      |> should
      |> match_equal(
        "Setup and teardown failures:\n  before_all in \"root\" stopped: the process that keeps its setup alive exited with Boom.\n    These tests had not started and were not run:\n      root > b\n      root > c\n",
      )
      |> require_match("each test that was not run should have its full name")
    }),

    it("format shows a stopped setup of the whole run without a scope", fn() {
      // Act
      let actual_value =
        format([
          SetupStopped(
            setup: BeforeAllSuitesHook,
            path: [],
            reason: "Boom",
            not_run: [["suite", "a"]],
          ),
        ])

      // Assert
      actual_value
      |> should
      |> match_equal(
        "Setup and teardown failures:\n  before_all_suites stopped: the process that keeps its setup alive exited with Boom.\n    These tests had not started and were not run:\n      suite > a\n",
      )
      |> require_match("a stopped run setup should have no scope names")
    }),

    it("format joins a scope of more than one name with >", fn() {
      // Act
      let actual_value =
        format([
          TeardownFailed(
            hook: AfterEachHook,
            path: ["root", "adds"],
            message: "no teardown",
          ),
        ])

      // Assert
      actual_value
      |> should
      |> match_equal(
        "Setup and teardown failures:\n  after_each in root > adds\n    no teardown\n",
      )
      |> require_match("the scope names should be joined with >")
    }),

    it("format_in_color makes the header bold red and the hook red", fn() {
      // Act
      let actual_value = format_in_color([cleanup_failure()])

      // Assert
      actual_value
      |> should
      |> match_equal(
        "\u{1b}[1m\u{1b}[31mSetup and teardown failures:\u{1b}[0m\u{1b}[0m\n  \u{1b}[31mafter_all in root\u{1b}[0m\n    no cleanup\n",
      )
      |> require_match("the header and the hook line should have colour")
    }),

    it("format_in_color makes a stopped setup red and its list plain", fn() {
      // Act
      let actual_value =
        format_in_color([
          SetupStopped(
            setup: BeforeAllHook,
            path: ["root"],
            reason: "Boom",
            not_run: [["root", "b"]],
          ),
        ])

      // Assert
      actual_value
      |> should
      |> match_equal(
        "\u{1b}[1m\u{1b}[31mSetup and teardown failures:\u{1b}[0m\u{1b}[0m\n  \u{1b}[31mbefore_all in \"root\" stopped: the process that keeps its setup alive exited with Boom.\u{1b}[0m\n    These tests had not started and were not run:\n      root > b\n",
      )
      |> require_match("only the first line of the failure should have colour")
    }),

    it("format_in_color gives no text when no teardown failed", fn() {
      // Act
      let actual_value = format_in_color([])

      // Assert
      actual_value
      |> should
      |> match_equal("")
      |> require_match("no hook failures should give no text")
    }),
  ])
}
