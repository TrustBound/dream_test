//// The section of a report that lists the teardown hooks that failed and
//// the setups that stopped.
////
//// A hook failure is not a test result, so the BDD and Gherkin
//// reporters show it in its own section, after the test results and before
//// the summary line. Use this module in a custom reporter to show the same
//// section.
////
//// ### Format the hook failure section <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/hook_failures/module.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/reporters/hook_failures.{format}
//// import dream_test/types.{type RunReport, get_hook_failures}
////
//// pub fn hook_failure_section(report: RunReport) -> String {
////   format(get_hook_failures(report))
////   // -> "Setup and teardown failures:\n  after_all in Database\n    could not drop the schema\n"
//// }
//// ```

import dream_test/internal/reporting/lines.{format_continuation}
import dream_test/reporters/ansi.{apply_if, bold, red}
import dream_test/types.{
  type HookFailure, SetupStopped, TeardownFailed, get_setup_hook_name,
  get_teardown_hook_name,
}
import gleam/list.{map}
import gleam/string.{concat, join}

/// Format the setup and teardown failures of a run without colour.
///
/// A failed teardown hook has a line with the hook name and its path (the
/// group names, and the test name last for a per-test hook; left out for a
/// hook of the whole run), and a line with the message. A
/// setup that stopped (`SetupStopped`) has the line
/// `<setup hook> in "<path>" stopped: the process that keeps its setup
/// alive exited with <reason>.` For the whole run, `in "<path>"` is left
/// out. When the setup did not run some tests, the line
/// `These tests had not started and were not run:` follows, then the full
/// name of each test, with its names joined by ` > `.
///
/// ## Parameters
///
/// - `failures`: the hook failures of the run, for example from
///   `types.get_hook_failures`
///
/// ## Returns
///
/// A header line and the lines of each failure, or `""` when `failures` is
/// empty.
///
/// ## Example
///
/// ### Format a setup that stopped <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/hook_failures/format.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/reporters/hook_failures.{format}
/// import dream_test/types.{BeforeAllHook, SetupStopped}
///
/// pub fn stopped_setup_section() -> String {
///   format([
///     SetupStopped(setup: BeforeAllHook, path: ["root"], reason: "Boom", not_run: [
///       ["root", "b"],
///       ["root", "c"],
///     ]),
///   ])
///   // -> "Setup and teardown failures:\n  before_all in \"root\" stopped: the process that keeps its setup alive exited with Boom.\n    These tests had not started and were not run:\n      root > b\n      root > c\n"
/// }
/// ```
pub fn format(failures failures: List(HookFailure)) -> String {
  format_section(failures, False)
}

/// Format the setup and teardown failures of a run with ANSI colour codes.
///
/// The header is bold red, and the first line of each failure is red. The
/// text is the same as the text of `format`.
///
/// ## Parameters
///
/// - `failures`: the hook failures of the run
///
/// ## Returns
///
/// A header line and the lines of each failure, or `""` when `failures` is
/// empty.
///
/// ## Example
///
/// ### Print the hook failures in color <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/reporters/hook_failures/format_in_color.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/reporters/hook_failures.{format_in_color}
/// import dream_test/types.{type RunReport, get_hook_failures}
/// import gleam/io.{print}
///
/// pub fn print_hook_failures_in_color(report: RunReport) -> Nil {
///   print(format_in_color(get_hook_failures(report)))
/// }
/// ```
pub fn format_in_color(failures failures: List(HookFailure)) -> String {
  format_section(failures, True)
}

fn format_section(failures: List(HookFailure), color: Bool) -> String {
  case failures {
    [] -> ""
    _ ->
      concat([
        apply_if(
          color,
          bold,
          apply_if(color, red, "Setup and teardown failures:"),
        ),
        "\n",
        ..format_failures(color, failures)
      ])
  }
}

/// The text of each failure, in order.
fn format_failures(color: Bool, failures: List(HookFailure)) -> List(String) {
  case failures {
    [] -> []
    [failure, ..rest] -> [
      format_failure(color, failure),
      ..format_failures(color, rest)
    ]
  }
}

fn format_failure(color: Bool, failure: HookFailure) -> String {
  case failure {
    TeardownFailed(hook: hook, path: path, message: message) ->
      get_failure_lines(color, set_path(get_teardown_hook_name(hook), path), [
        message,
      ])
    SetupStopped(setup: setup, path: path, reason: reason, not_run: not_run) ->
      get_failure_lines(
        color,
        get_setup_hook_name(setup)
          <> get_quoted_path(path)
          <> " stopped: the process that keeps its setup alive exited with "
          <> reason
          <> ".",
        get_not_run_lines(not_run),
      )
  }
}

/// The first line of a failure in red, then each detail line.
fn get_failure_lines(
  color: Bool,
  title: String,
  details: List(String),
) -> String {
  concat([
    "  ",
    apply_if(color, red, title),
    "\n",
    ..map(details, format_detail_line)
  ])
}

/// One detail line of a failure, indented under its first line. Each line
/// of a detail of more than one line keeps the indent.
fn format_detail_line(detail: String) -> String {
  "    " <> format_continuation(detail, "    ") <> "\n"
}

/// The lines that name the tests that a stopped setup did not run, or no
/// line when it did not skip a test.
fn get_not_run_lines(not_run: List(List(String))) -> List(String) {
  case not_run {
    [] -> []
    _ -> [
      "These tests had not started and were not run:",
      ..map(not_run, get_not_run_name)
    ]
  }
}

/// The full name of a test that did not run, indented under its heading.
fn get_not_run_name(full_name: List(String)) -> String {
  "  " <> join(full_name, " > ")
}

fn get_quoted_path(path: List(String)) -> String {
  case path {
    [] -> ""
    _ -> " in \"" <> join(path, " > ") <> "\""
  }
}

fn set_path(name: String, path: List(String)) -> String {
  case path {
    [] -> name
    _ -> name <> " in " <> join(path, " > ")
  }
}
