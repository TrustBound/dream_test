import dream_test/file.{error_to_string, write}
import dream_test/reporters/bdd.{set_failures_only}
import dream_test/reporters/json.{format}
import dream_test/reporters/types.{Custom} as _
import dream_test/runner.{run, set_exit_on_failure, set_results_reporters}
import dream_test/types.{
  type AssertionFailure, type RunReport, type TestResult, get_full_name,
  get_tests, is_failure,
}
import gleam/list.{filter, map}
import gleam/string.{concat, join}
import snippets/guides/reporters_shop.{shop_tests}

/// Where the JSON report goes.
pub const json_path = "build/test-report.json"

pub fn main() {
  runner.new([shop_tests()])
  |> set_results_reporters([
    bdd.new() |> set_failures_only(),
    Custom(github_annotations),
    Custom(write_json),
  ])
  |> set_exit_on_failure()
  |> run()
}

/// Formats each failed test as a GitHub Actions error annotation, one
/// line for each test.
pub fn github_annotations(report: RunReport) -> String {
  get_tests(report)
  |> filter(is_failed)
  |> map(annotation)
  |> concat
}

/// Writes the JSON report to a file, and says where it went.
pub fn write_json(report: RunReport) -> String {
  case write(json_path, format(report)) {
    Ok(Nil) -> "JSON report: " <> json_path <> "\n"
    Error(error) -> "No JSON report: " <> error_to_string(error) <> "\n"
  }
}

fn is_failed(result: TestResult) -> Bool {
  is_failure(result.status)
}

fn annotation(result: TestResult) -> String {
  let name = join(get_full_name(result.groups, result.name), " > ")
  let messages = join(map(result.failures, message), "; ")
  "::error title=" <> name <> "::" <> messages <> "\n"
}

fn message(failure: AssertionFailure) -> String {
  failure.message
}
