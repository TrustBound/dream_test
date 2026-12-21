//// Coverage as a Markdown table.
////
//// The table is GitHub-flavoured Markdown. On GitHub Actions, write it to
//// the job summary: pass the path in `$GITHUB_STEP_SUMMARY` to
//// `coverage.set_markdown_path`. Call `render` yourself to get the text without
//// a file, for example to post it as a pull request comment.
////
//// ### Write the table to the job summary <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/markdown/module.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/coverage.{type CoverageConfig, new, set_markdown_path}
////
//// pub fn write_job_summary(summary_path: String) -> CoverageConfig {
////   new()
////   |> set_markdown_path(summary_path)
//// }
//// ```
////
//// ## Example output
////
//// ```markdown
//// ## Coverage
////
//// | File | Lines | Cover | Missing | Excluded |
//// | --- | ---: | ---: | --- | --- |
//// | src/app/cart.gleam | 18/20 | 90.0% | 12-13 | 40-44 (debug only) |
//// | src/app/generated/db.gleam |  |  |  | excluded: matches src/app/generated/\*\* |
//// | Total | 18/20 | 90.0% |  |  |
////
//// Excluded: 1 file, 5 lines in 1 file
//// ```
////
//// Every file is listed, sorted by path. The table options of the coverage
//// table (`sort_by_coverage`, `omit_complete_files`, `color`) do not change it.
//// Text in a cell has its Markdown characters escaped with `\`, so a `|` or
//// a `*` in a path or a reason shows as written.
////
//// ## Import Style
////
//// ### Import the Markdown module <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/markdown/module_import_style.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/coverage_reports/markdown.{render}
//// import dream_test/coverage_reports/report.{new}
////
//// pub fn empty_table() -> String {
////   render(new([]))
//// }
//// ```

import dream_test/coverage_reports/report.{
  type CoverageReport, type ExcludedFile, type FileCoverage,
  count_executable_lines, count_hit_lines, count_total_executable_lines,
  count_total_hit_lines, files, get_excluded_files, get_excluded_source_path,
  get_ignored_ranges, get_source_path,
}
import dream_test/coverage_reports/text.{
  format_excluded_file, format_ignored_range, format_line_counts,
  format_missed_lines, percent,
}
import gleam/list.{fold, map}
import gleam/option.{None, Some}
import gleam/string.{concat, join, replace}

/// Render a coverage report as a Markdown table.
///
/// ## Parameters
///
/// - `report`: the report to render
///
/// ## Returns
///
/// A `## Coverage` heading, the table, and an `Excluded:` line when the
/// report left files or lines out. The text ends with a newline.
///
/// ## Example
///
/// ### Render a report as a Markdown table <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/markdown/render.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/markdown.{render}
/// import dream_test/coverage_reports/report.{LineCoverage, file, new}
///
/// pub fn half_covered_table() -> String {
///   new([
///     file("src/a.gleam", [
///       LineCoverage(line: 1, calls: 1),
///       LineCoverage(line: 2, calls: 0),
///     ]),
///   ])
///   |> render()
///   // -> "## Coverage\n\n| File | Lines | Cover | Missing | Excluded |\n| --- | ---: | ---: | --- | --- |\n| src/a.gleam | 1/2 | 50.0% | 2 |  |\n| Total | 1/2 | 50.0% |  |  |\n"
/// }
/// ```
pub fn render(report coverage_report: CoverageReport) -> String {
  let hit = count_total_hit_lines(coverage_report)
  let total = count_total_executable_lines(coverage_report)
  concat([
    "## Coverage\n\n",
    "| File | Lines | Cover | Missing | Excluded |\n",
    "| --- | ---: | ---: | --- | --- |\n",
    concat(map(files(coverage_report), format_file_row)),
    concat(map(get_excluded_files(coverage_report), format_excluded_file_row)),
    row([
      "Total",
      format_line_counts(hit: hit, total: total),
      percent(hit: hit, total: total),
      "",
      "",
    ]),
    format_excluded_summary(coverage_report),
  ])
}

fn format_file_row(file: FileCoverage) -> String {
  let hit = count_hit_lines(file)
  let total = count_executable_lines(file)
  row([
    get_source_path(file),
    format_line_counts(hit: hit, total: total),
    percent(hit: hit, total: total),
    join(format_missed_lines(file), ", "),
    join(map(get_ignored_ranges(file), format_ignored_range), ", "),
  ])
}

fn format_excluded_file_row(file: ExcludedFile) -> String {
  row([
    get_excluded_source_path(file),
    "",
    "",
    "",
    format_excluded_file(file),
  ])
}

fn row(cells: List(String)) -> String {
  "| " <> join(map(cells, escape), " | ") <> " |\n"
}

fn format_excluded_summary(coverage_report: CoverageReport) -> String {
  case text.format_excluded_summary(coverage_report) {
    Some(summary) -> "\n" <> summary <> "\n"
    None -> ""
  }
}

/// Put a `\` before each character that Markdown or a table cell gives a
/// meaning to. The backslash goes first, so it is not escaped twice.
fn escape(text: String) -> String {
  fold(markdown_characters, text, format_character)
}

const markdown_characters = [
  "\\", "|", "*", "_", "`", "[", "]", "<", ">", "#", "~",
]

fn format_character(text: String, character: String) -> String {
  replace(text, character, "\\" <> character)
}
