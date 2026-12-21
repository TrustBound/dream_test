//// Coverage as a JSON summary.
////
//// `coverage.set_json_path` writes this summary to a file when coverage
//// finishes. Call `render` yourself to get the text without a file, for
//// example to send it to another service.
////
//// ### Write the JSON summary to a file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/json_summary/module.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/coverage.{type CoverageConfig, new, set_json_path}
////
//// pub fn write_json_summary() -> CoverageConfig {
////   new()
////   |> set_json_path("build/coverage/coverage.json")
//// }
//// ```
////
//// ## Schema
////
//// The keys are always in this order. A new key is only added at the end of
//// an object, and `version` changes when a key changes meaning. This is the
//// summary of a run that measures `src/app`, with two files excluded:
////
//// ### A JSON summary <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/outputs/guide_coverage_json.txt"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```text
//// {"version":1,"files":[{"path":"src/app/cart.gleam","lines_hit":3,"lines_total":3,"percent":100.0,"missing":[],"ignored":[]}],"excluded_files":[{"path":"src/app/generated/db.gleam","pattern":"src/app/generated/**","reason":"generated code"},{"path":"src/app/internal/debug.gleam","pattern":"src/app/internal/**","reason":"debug helpers"}],"total":{"lines_hit":3,"lines_total":3,"percent":100.0},"minimum_percent":90.0,"minimum_percent_per_file":null}
//// ```
////
//// - `version`: the schema version, `1`.
//// - `files`: one object for each measured file, sorted by path: `path`
////   (relative to the project root), `lines_hit` (executable lines that
////   ran), `lines_total` (executable lines), `percent` (rounded down;
////   `null` with no lines), `missing` (ranges such as
////   `{"first": 12, "last": 13}`) and `ignored` (ranges with a `reason`).
//// - `excluded_files`: `path`, the `pattern` that matched, and the
////   `reason`, or `null` when there is no reason.
//// - `total`: `lines_hit`, `lines_total` and `percent` of all files.
//// - `minimum_percent` and `minimum_percent_per_file`: `null` when no
////   minimum is set.
////
//// `minimum_percent` comes from `coverage.set_minimum_percent` and
//// `minimum_percent_per_file` from `coverage.set_minimum_percent_per_file`.
////
//// Files are sorted by path. Excluded files and ignored lines are never
//// counted in `lines_hit` or `lines_total`.
////
//// ## Import Style
////
//// ### Import the JSON summary module <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/json_summary/module_import_style.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/coverage_reports/json_summary.{
////   type Options, options, set_minimum_percent,
//// }
////
//// pub fn eighty_percent_minimum() -> Options {
////   options()
////   |> set_minimum_percent(80.0)
//// }
//// ```

import dream_test/coverage_reports/report.{
  type CoverageReport, type ExcludedFile, type FileCoverage, type IgnoredRange,
  count_executable_lines, count_hit_lines, count_total_executable_lines,
  count_total_hit_lines, files, get_excluded_files, get_excluded_pattern,
  get_excluded_reason, get_excluded_source_path, get_ignored_first_line,
  get_ignored_last_line, get_ignored_ranges, get_ignored_reason,
  get_missed_ranges, get_source_path,
}
import gleam/int.{to_float}
import gleam/json.{
  type Json, array, float, null, nullable, object, string, to_string,
}
import gleam/option.{type Option, None, Some}

/// The settings that `render` writes into the summary next to the report.
///
/// Build one with `json_summary.options`, then set values with
/// `json_summary.set_minimum_percent` and `json_summary.set_minimum_percent_per_file`.
/// `coverage.set_json_path` fills it from your coverage settings.
pub opaque type Options {
  Options(
    minimum_percent: Option(Float),
    minimum_percent_per_file: Option(Float),
  )
}

/// Options with no values set: both minimums render as `null`.
///
/// ## Returns
///
/// The options with no minimum and no per-file minimum.
///
/// ## Example
///
/// ### Render with no minimums <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/json_summary/options.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/json_summary.{options, render}
/// import dream_test/coverage_reports/report.{type CoverageReport}
///
/// pub fn render_without_minimums(coverage_report: CoverageReport) -> String {
///   render(report: coverage_report, options: options())
/// }
/// ```
pub fn options() -> Options {
  Options(minimum_percent: None, minimum_percent_per_file: None)
}

/// Set the minimum for the whole run, rendered as `minimum_percent`.
///
/// ## Parameters
///
/// - `options`: the options to change
/// - `percent`: the minimum, as given to `coverage.set_minimum_percent`
///
/// ## Returns
///
/// The updated options.
///
/// ## Example
///
/// ### Set a minimum total percent <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/json_summary/minimum_percent.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/json_summary.{
///   type Options, options, set_minimum_percent,
/// }
///
/// pub fn total_minimum_of_eighty() -> Options {
///   options()
///   |> set_minimum_percent(80.0)
/// }
/// ```
pub fn set_minimum_percent(
  options options: Options,
  percent percent: Float,
) -> Options {
  Options(..options, minimum_percent: Some(percent))
}

/// Set the minimum for each file, rendered as `minimum_percent_per_file`.
///
/// ## Parameters
///
/// - `options`: the options to change
/// - `percent`: the minimum, as given to `coverage.set_minimum_percent_per_file`
///
/// ## Returns
///
/// The updated options.
///
/// ## Example
///
/// ### Set a minimum percent for each file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/json_summary/minimum_percent_per_file.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/json_summary.{
///   type Options, options, set_minimum_percent_per_file,
/// }
///
/// pub fn file_minimum_of_fifty() -> Options {
///   options()
///   |> set_minimum_percent_per_file(50.0)
/// }
/// ```
pub fn set_minimum_percent_per_file(
  options options: Options,
  percent percent: Float,
) -> Options {
  Options(..options, minimum_percent_per_file: Some(percent))
}

/// Render a coverage report as a JSON summary.
///
/// ## Parameters
///
/// - `report`: the report to render
/// - `options`: the minimums to write next to the report, from
///   `json_summary.options`
///
/// ## Returns
///
/// One line of JSON in the schema above, with a newline at the end.
///
/// ## Example
///
/// ### Render a report as JSON <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/json_summary/render.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/json_summary.{options, render}
/// import dream_test/coverage_reports/report.{LineCoverage, file, new}
///
/// pub fn half_covered_json() -> String {
///   new([
///     file("src/a.gleam", [
///       LineCoverage(line: 1, calls: 1),
///       LineCoverage(line: 2, calls: 0),
///     ]),
///   ])
///   |> render(options: options())
///   // -> "{\"version\":1,\"files\":[{\"path\":\"src/a.gleam\",\"lines_hit\":1,\"lines_total\":2,\"percent\":50.0,\"missing\":[{\"first\":2,\"last\":2}],\"ignored\":[]}],\"excluded_files\":[],\"total\":{\"lines_hit\":1,\"lines_total\":2,\"percent\":50.0},\"minimum_percent\":null,\"minimum_percent_per_file\":null}\n"
/// }
/// ```
pub fn render(
  report coverage_report: CoverageReport,
  options options: Options,
) -> String {
  let hit = count_total_hit_lines(coverage_report)
  let total = count_total_executable_lines(coverage_report)
  object([
    #("version", json.int(1)),
    #("files", array(files(coverage_report), file_json)),
    #(
      "excluded_files",
      array(get_excluded_files(coverage_report), excluded_file_json),
    ),
    #("total", counts_json(hit, total)),
    #("minimum_percent", nullable(options.minimum_percent, float)),
    #(
      "minimum_percent_per_file",
      nullable(options.minimum_percent_per_file, float),
    ),
  ])
  |> to_string()
  |> add_newline()
}

fn add_newline(text: String) -> String {
  text <> "\n"
}

fn file_json(file: FileCoverage) -> Json {
  let hit = count_hit_lines(file)
  let total = count_executable_lines(file)
  object([
    #("path", string(get_source_path(file))),
    #("lines_hit", json.int(hit)),
    #("lines_total", json.int(total)),
    #("percent", percent_json(hit, total)),
    #("missing", array(get_missed_ranges(file), missed_range_json)),
    #("ignored", array(get_ignored_ranges(file), ignored_range_json)),
  ])
}

fn counts_json(hit: Int, total: Int) -> Json {
  object([
    #("lines_hit", json.int(hit)),
    #("lines_total", json.int(total)),
    #("percent", percent_json(hit, total)),
  ])
}

/// One decimal place, rounded down like the table, so `100.0` means every
/// line ran. No executable lines gives `null`.
fn percent_json(hit: Int, total: Int) -> Json {
  case total {
    0 -> null()
    _ -> float(to_float(hit * 1000 / total) /. 10.0)
  }
}

fn missed_range_json(range: #(Int, Int)) -> Json {
  object([#("first", json.int(range.0)), #("last", json.int(range.1))])
}

fn ignored_range_json(range: IgnoredRange) -> Json {
  object([
    #("first", json.int(get_ignored_first_line(range))),
    #("last", json.int(get_ignored_last_line(range))),
    #("reason", nullable(get_ignored_reason(range), string)),
  ])
}

fn excluded_file_json(file: ExcludedFile) -> Json {
  object([
    #("path", string(get_excluded_source_path(file))),
    #("pattern", string(get_excluded_pattern(file))),
    #("reason", nullable(get_excluded_reason(file), string)),
  ])
}
