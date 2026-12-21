//// Coverage data: which executable lines ran, and how often.
////
//// A `CoverageReport` is what `coverage.finish` returns. The coverage table
//// reporter renders one, and you can read one yourself to build your own
//// output (for example, CI annotations or a custom summary).
////
//// ## Reading a report
////
//// ### Print the line counts of each file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/module.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/coverage_reports/report.{
////   type CoverageReport, type FileCoverage, count_executable_lines,
////   count_hit_lines, files, get_source_path,
//// }
//// import gleam/int.{to_string}
//// import gleam/io.{println}
//// import gleam/list.{each}
////
//// pub fn print_summary(coverage_report: CoverageReport) -> Nil {
////   each(files(coverage_report), print_file)
//// }
////
//// fn print_file(file: FileCoverage) -> Nil {
////   println(
////     get_source_path(file)
////     <> ": "
////     <> to_string(count_hit_lines(file))
////     <> "/"
////     <> to_string(count_executable_lines(file)),
////   )
//// }
//// ```
////
//// ## Building a report
////
//// `report.new` and `report.file` build a report from line counts you already
//// have, so you can render it with the same table reporter.
////
//// ## What was left out
////
//// A report also holds what coverage left out, and why. `ignored_ranges`
//// gives the lines of a file that `coverage:ignore` markers left out, with
//// the text after each marker as the reason. `excluded_files` gives the
//// files that `coverage.exclude` patterns left out, with the pattern and its
//// reason. Use them to show exclusions in your own output.
////
//// ## Available Functions
////
//// | Category           | Functions                                             |
//// |--------------------|-------------------------------------------------------|
//// | **Build**          | `new`, `file`, `add_ignored_ranges`,                  |
//// |                    | `add_excluded_files`                                  |
//// | **Files**          | `files`, `source_path`, `lines`, `missed_ranges`      |
//// | **Counts**         | `count_hit_lines`, `count_executable_lines`,            |
//// |                    | `count_total_hit_lines`, `count_total_executable_lines` |
//// | **Excluded**       | `ignored_ranges`, `excluded_files`                    |
//// | **Line accuracy**  | `add_inexact_line_files`, `get_inexact_line_files`       |
//// | **Ignored ranges** | `format_ignored_range`, `get_ignored_first_line`,                |
//// |                    | `get_ignored_last_line`, `get_ignored_reason`                 |
//// | **Excluded files** | `format_excluded_file`, `get_excluded_source_path`,              |
//// |                    | `get_excluded_pattern`, `get_excluded_reason`                 |
////
//// ## Import Style
////
//// ### Import the report types <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/module_import_style.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/coverage_reports/report.{
////   type CoverageReport, LineCoverage, file, new,
//// }
////
//// pub fn cart_report() -> CoverageReport {
////   new([
////     file("src/app/cart.gleam", [LineCoverage(line: 3, calls: 1)]),
////   ])
//// }
//// ```

import gleam/int.{compare}
import gleam/list.{append, count, filter, fold, length, map, reverse, sort}
import gleam/option.{type Option, None, Some}
import gleam/order.{type Order}

/// The coverage of every measured source file.
///
/// Build one with `report.new`, or get one from `coverage.finish`.
pub opaque type CoverageReport {
  CoverageReport(
    files: List(FileCoverage),
    excluded_files: List(ExcludedFile),
    inexact_line_files: List(String),
  )
}

/// The coverage of one source file.
///
/// Build one with `report.file`.
pub opaque type FileCoverage {
  FileCoverage(
    source_path: String,
    lines: List(LineCoverage),
    ignored_ranges: List(IgnoredRange),
  )
}

/// Consecutive lines of a source file that `coverage:ignore` markers left
/// out of coverage.
///
/// Build one with `report.ignored_range`. Read it with `get_ignored_first_line`,
/// `get_ignored_last_line` and `get_ignored_reason`.
pub opaque type IgnoredRange {
  IgnoredRange(first_line: Int, last_line: Int, reason: Option(String))
}

/// A source file that a `coverage.exclude` pattern left out of coverage.
///
/// Build one with `report.excluded_file`. Read it with
/// `get_excluded_source_path`, `get_excluded_pattern` and `get_excluded_reason`.
pub opaque type ExcludedFile {
  ExcludedFile(source_path: String, pattern: String, reason: Option(String))
}

/// How many times one executable line ran.
///
/// - `line`: the 1-based line number in the source file
/// - `calls`: how many times the line ran (0 means it never ran)
pub type LineCoverage {
  /// Record how often a measured source line ran.
  LineCoverage(line: Int, calls: Int)
}

/// Build an ignored line range.
///
/// Use it to build a report yourself, for example to test your own output.
/// `coverage.finish` builds these for you from `coverage:ignore` markers.
///
/// ## Parameters
///
/// - `first_line`: the first ignored line, 1-based
/// - `last_line`: the last ignored line (equal to `first_line` for one line)
/// - `reason`: the text after the marker, or `None` when the marker has no
///   text
///
/// ## Returns
///
/// The ignored range.
///
/// ## Example
///
/// ### Build an ignored range with a reason <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/ignored_range.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{type IgnoredRange, ignored_range}
/// import gleam/option.{Some}
///
/// pub fn debug_only_range() -> IgnoredRange {
///   ignored_range(first_line: 40, last_line: 44, reason: Some("debug only"))
/// }
/// ```
pub fn ignored_range(
  first_line first_line: Int,
  last_line last_line: Int,
  reason reason: Option(String),
) -> IgnoredRange {
  IgnoredRange(first_line: first_line, last_line: last_line, reason: reason)
}

/// The first line of an ignored range, 1-based.
///
/// ## Example
///
/// ### Read the first line of a range <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/ignored_first_line.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{get_ignored_first_line, ignored_range}
/// import gleam/option.{None}
///
/// pub fn range_starts_at_line_forty() -> Int {
///   ignored_range(first_line: 40, last_line: 44, reason: None)
///   |> get_ignored_first_line()
///   // -> 40
/// }
/// ```
pub fn get_ignored_first_line(range range: IgnoredRange) -> Int {
  range.first_line
}

/// The last line of an ignored range. It equals the first line when the
/// range has one line.
///
/// ## Example
///
/// ### Read the last line of a range <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/ignored_last_line.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{get_ignored_last_line, ignored_range}
/// import gleam/option.{None}
///
/// pub fn range_ends_at_line_forty_four() -> Int {
///   ignored_range(first_line: 40, last_line: 44, reason: None)
///   |> get_ignored_last_line()
///   // -> 44
/// }
/// ```
pub fn get_ignored_last_line(range range: IgnoredRange) -> Int {
  range.last_line
}

/// The text after the marker of an ignored range, or `None` when the marker
/// has no text.
///
/// ## Example
///
/// ### Read the reason of a range <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/ignored_reason.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{get_ignored_reason, ignored_range}
/// import gleam/option.{type Option, Some}
///
/// pub fn range_reason_is_debug_only() -> Option(String) {
///   ignored_range(first_line: 40, last_line: 44, reason: Some("debug only"))
///   |> get_ignored_reason()
///   // -> Some("debug only")
/// }
/// ```
pub fn get_ignored_reason(range range: IgnoredRange) -> Option(String) {
  range.reason
}

/// Build an excluded file.
///
/// Use it to build a report yourself, for example to test your own output.
/// `coverage.finish` builds these for you from `coverage.exclude` patterns.
///
/// ## Parameters
///
/// - `source_path`: the excluded file, for example
///   `src/app/generated/db.gleam`
/// - `pattern`: the first pattern that matches the file
/// - `reason`: the reason given to `coverage.omit_with_reason`, or `None`
///   for `coverage.exclude`
///
/// ## Returns
///
/// The excluded file.
///
/// ## Example
///
/// ### Build an excluded file with a reason <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/excluded_file.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{type ExcludedFile, excluded_file}
/// import gleam/option.{Some}
///
/// pub fn generated_database_file() -> ExcludedFile {
///   excluded_file(
///     source_path: "src/app/generated/db.gleam",
///     pattern: "src/app/generated/**",
///     reason: Some("generated code"),
///   )
/// }
/// ```
pub fn excluded_file(
  source_path source_path: String,
  pattern pattern: String,
  reason reason: Option(String),
) -> ExcludedFile {
  ExcludedFile(source_path: source_path, pattern: pattern, reason: reason)
}

/// The path of an excluded file.
///
/// ## Example
///
/// ### Read the path of an excluded file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/excluded_source_path.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{
///   excluded_file, get_excluded_source_path,
/// }
/// import gleam/option.{None}
///
/// pub fn excluded_path_is_generated_database() -> String {
///   excluded_file(
///     source_path: "src/app/generated/db.gleam",
///     pattern: "src/app/generated/**",
///     reason: None,
///   )
///   |> get_excluded_source_path()
///   // -> "src/app/generated/db.gleam"
/// }
/// ```
pub fn get_excluded_source_path(file file: ExcludedFile) -> String {
  file.source_path
}

/// The first exclude pattern that matches an excluded file.
///
/// ## Example
///
/// ### Read the pattern of an excluded file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/excluded_pattern.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{excluded_file, get_excluded_pattern}
/// import gleam/option.{None}
///
/// pub fn excluded_pattern_is_generated_folder() -> String {
///   excluded_file(
///     source_path: "src/app/generated/db.gleam",
///     pattern: "src/app/generated/**",
///     reason: None,
///   )
///   |> get_excluded_pattern()
///   // -> "src/app/generated/**"
/// }
/// ```
pub fn get_excluded_pattern(file file: ExcludedFile) -> String {
  file.pattern
}

/// The reason an excluded file was left out, or `None` when the pattern was
/// given with `coverage.exclude`.
///
/// ## Example
///
/// ### Read the reason of an excluded file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/excluded_reason.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{excluded_file, get_excluded_reason}
/// import gleam/option.{type Option, Some}
///
/// pub fn excluded_reason_is_generated_code() -> Option(String) {
///   excluded_file(
///     source_path: "src/app/generated/db.gleam",
///     pattern: "src/app/generated/**",
///     reason: Some("generated code"),
///   )
///   |> get_excluded_reason()
///   // -> Some("generated code")
/// }
/// ```
pub fn get_excluded_reason(file file: ExcludedFile) -> Option(String) {
  file.reason
}

/// Build a report from file coverages.
///
/// Files keep the order you give.
///
/// ## Example
///
/// ### Build a report with one file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/new.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{
///   type CoverageReport, LineCoverage, file, new,
/// }
///
/// pub fn report_with_one_file() -> CoverageReport {
///   new([
///     file("src/app/cart.gleam", [LineCoverage(line: 3, calls: 1)]),
///   ])
/// }
/// ```
pub fn new(files files: List(FileCoverage)) -> CoverageReport {
  CoverageReport(files: files, excluded_files: [], inexact_line_files: [])
}

/// Build the coverage of one source file.
///
/// Lines are sorted by line number. A line number that appears more than once
/// keeps every entry, so give each executable line once.
///
/// ## Example
///
/// ### Build a file with unsorted lines <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/file.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{type FileCoverage, LineCoverage, file}
///
/// pub fn cart_file_with_sorted_lines() -> FileCoverage {
///   file("src/app/cart.gleam", [
///     LineCoverage(line: 4, calls: 0),
///     LineCoverage(line: 3, calls: 2),
///   ])
///   // lines are stored as line 3, then line 4
/// }
/// ```
pub fn file(
  source_path source_path: String,
  lines lines: List(LineCoverage),
) -> FileCoverage {
  FileCoverage(
    source_path: source_path,
    lines: sort(lines, compare_lines),
    ignored_ranges: [],
  )
}

/// Add the line ranges that coverage markers left out of a file.
///
/// The ranges are added to the ones the file already has, then sorted by
/// first line. They do not change the counts: give `report.file` only the
/// lines that are measured.
///
/// ## Parameters
///
/// - `file`: the file coverage to add the ranges to
/// - `ranges`: the ignored line ranges, with their reasons
///
/// ## Returns
///
/// The file coverage with the ranges.
///
/// ## Example
///
/// ### Ignore lines of a file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/add_ignored_ranges.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{
///   type FileCoverage, LineCoverage, add_ignored_ranges, file, ignored_range,
/// }
/// import gleam/option.{Some}
///
/// pub fn cart_file_with_debug_lines_ignored() -> FileCoverage {
///   file("src/app/cart.gleam", [LineCoverage(line: 3, calls: 1)])
///   |> add_ignored_ranges([
///     ignored_range(first_line: 40, last_line: 44, reason: Some("debug only")),
///   ])
/// }
/// ```
pub fn add_ignored_ranges(
  file file: FileCoverage,
  ranges ranges: List(IgnoredRange),
) -> FileCoverage {
  FileCoverage(
    ..file,
    ignored_ranges: sort(append(file.ignored_ranges, ranges), compare_ranges),
  )
}

/// The line ranges that coverage markers left out of a file, sorted by
/// first line.
///
/// `coverage.finish` fills them in for every file in the report, also for
/// files that only `coverage.add_lcov_source` covers.
///
/// ## Example
///
/// ### Read the ignored ranges of a file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/ignored_ranges.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{
///   type IgnoredRange, add_ignored_ranges, file, get_ignored_ranges, ignored_range,
/// }
/// import gleam/option.{None}
///
/// pub fn ignored_ranges_of_cart_file() -> List(IgnoredRange) {
///   file("src/app/cart.gleam", [])
///   |> add_ignored_ranges([
///     ignored_range(first_line: 71, last_line: 71, reason: None),
///   ])
///   |> get_ignored_ranges()
///   // -> [report.ignored_range(first_line: 71, last_line: 71, reason: None)]
/// }
/// ```
pub fn get_ignored_ranges(file file: FileCoverage) -> List(IgnoredRange) {
  file.ignored_ranges
}

/// Add the source files that exclude patterns left out of a report.
///
/// The files are added after the ones the report already has, in the order
/// given. They do not change the counts.
///
/// ## Parameters
///
/// - `report`: the report to add the files to
/// - `files`: the excluded files, with their patterns and reasons
///
/// ## Returns
///
/// The report with the excluded files.
///
/// ## Example
///
/// ### Exclude a generated file from a report <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/add_excluded_files.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{
///   type CoverageReport, LineCoverage, add_excluded_files, excluded_file, file,
///   new,
/// }
/// import gleam/option.{Some}
///
/// pub fn report_with_generated_file_excluded() -> CoverageReport {
///   let cart_file = file("src/app/cart.gleam", [LineCoverage(line: 3, calls: 1)])
///   new([cart_file])
///   |> add_excluded_files([
///     excluded_file(
///       source_path: "src/app/generated/db.gleam",
///       pattern: "src/app/generated/**",
///       reason: Some("generated code"),
///     ),
///   ])
/// }
/// ```
pub fn add_excluded_files(
  report report: CoverageReport,
  files files: List(ExcludedFile),
) -> CoverageReport {
  CoverageReport(..report, excluded_files: append(report.excluded_files, files))
}

/// The source files that exclude patterns left out of a report.
///
/// `coverage.finish` gives them sorted by path.
///
/// ## Example
///
/// ### Read the excluded files of a report <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/excluded_files.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{
///   type ExcludedFile, add_excluded_files, excluded_file, get_excluded_files, new,
/// }
/// import gleam/option.{None}
///
/// pub fn excluded_files_of_report() -> List(ExcludedFile) {
///   let generated_file =
///     excluded_file(
///       source_path: "src/app/generated/db.gleam",
///       pattern: "src/app/generated/**",
///       reason: None,
///     )
///   new([])
///   |> add_excluded_files([generated_file])
///   |> get_excluded_files()
///   // -> [generated_file]
/// }
/// ```
pub fn get_excluded_files(report report: CoverageReport) -> List(ExcludedFile) {
  report.excluded_files
}

/// Mark source files whose line numbers may be off.
///
/// `coverage.finish` adds every measured `.gleam` file that a Gleam version
/// before 1.19 built. Those versions map only the first line of each function
/// to its Gleam source line, so the other lines of a function can have the
/// wrong number. Call it yourself when you build a report from other data.
///
/// ## Parameters
///
/// - `report`: the report to add to
/// - `source_paths`: the source files, added after the files already marked
///
/// ## Returns
///
/// The report with the files marked.
///
/// ## Example
///
/// ### Mark a file as having inexact lines <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/add_inexact_line_files.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{
///   type CoverageReport, LineCoverage, add_inexact_line_files, file, new,
/// }
///
/// pub fn report_with_inexact_cart_lines() -> CoverageReport {
///   let cart_file = file("src/app/cart.gleam", [LineCoverage(line: 3, calls: 1)])
///   new([cart_file])
///   |> add_inexact_line_files(["src/app/cart.gleam"])
/// }
/// ```
pub fn add_inexact_line_files(
  report report: CoverageReport,
  source_paths source_paths: List(String),
) -> CoverageReport {
  CoverageReport(
    ..report,
    inexact_line_files: append(report.inexact_line_files, source_paths),
  )
}

/// The source files whose line numbers may be off, because a Gleam version
/// before 1.19 built them.
///
/// `coverage.finish` gives them sorted by path. The list is empty when every
/// measured file has exact line numbers. Use it to warn in your own output,
/// as the coverage table does.
///
/// ## Example
///
/// ### Read the files with inexact lines <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/inexact_line_files.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{
///   add_inexact_line_files, get_inexact_line_files, new,
/// }
///
/// pub fn inexact_line_files_of_report() -> List(String) {
///   new([])
///   |> add_inexact_line_files(["src/app/cart.gleam"])
///   |> get_inexact_line_files()
///   // -> ["src/app/cart.gleam"]
/// }
/// ```
pub fn get_inexact_line_files(report report: CoverageReport) -> List(String) {
  report.inexact_line_files
}

/// The files of a report, in the order they were given.
///
/// ## Example
///
/// ### Read the files of a report <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/files.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{
///   type FileCoverage, LineCoverage, file, files, new,
/// }
///
/// pub fn files_of_report() -> List(FileCoverage) {
///   let cart_file = file("src/app/cart.gleam", [LineCoverage(line: 3, calls: 1)])
///   new([cart_file])
///   |> files()
///   // -> [cart_file]
/// }
/// ```
pub fn files(report report: CoverageReport) -> List(FileCoverage) {
  report.files
}

/// The path of the source file, for example `src/app/cart.gleam`.
///
/// ## Example
///
/// ### Read the path of a file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/source_path.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{file, get_source_path}
///
/// pub fn source_path_of_cart_file() -> String {
///   file("src/app/cart.gleam", [])
///   |> get_source_path()
///   // -> "src/app/cart.gleam"
/// }
/// ```
pub fn get_source_path(file file: FileCoverage) -> String {
  file.source_path
}

/// The executable lines of the file, sorted by line number.
///
/// ## Example
///
/// ### Read the lines of a file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/lines.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{
///   type LineCoverage, LineCoverage, file, lines,
/// }
///
/// pub fn lines_of_file() -> List(LineCoverage) {
///   file("src/a.gleam", [LineCoverage(line: 3, calls: 1)])
///   |> lines()
///   // -> [LineCoverage(line: 3, calls: 1)]
/// }
/// ```
pub fn lines(file file: FileCoverage) -> List(LineCoverage) {
  file.lines
}

/// The lines of a file that did not run, as ranges of line numbers.
///
/// Consecutive line numbers merge into one range. A single line is a range
/// whose first and last line are the same.
///
/// ## Parameters
///
/// - `file`: the file to read
///
/// ## Returns
///
/// `#(first_line, last_line)` pairs, sorted by line number.
///
/// ## Example
///
/// ### Find the missed line ranges <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/missed_ranges.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{LineCoverage, file, get_missed_ranges}
///
/// pub fn missed_ranges_of_file() -> List(#(Int, Int)) {
///   file("src/a.gleam", [
///     LineCoverage(line: 1, calls: 0),
///     LineCoverage(line: 2, calls: 0),
///     LineCoverage(line: 3, calls: 1),
///     LineCoverage(line: 5, calls: 0),
///   ])
///   |> get_missed_ranges()
///   // -> [#(1, 2), #(5, 5)]
/// }
/// ```
pub fn get_missed_ranges(file file: FileCoverage) -> List(#(Int, Int)) {
  file.lines
  |> filter(is_missed)
  |> map(get_line_number)
  |> join_ranges(None, [])
}

/// Count the lines of a file that ran at least once.
///
/// ## Example
///
/// ### Count the lines that ran <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/hit_line_count.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{LineCoverage, count_hit_lines, file}
///
/// pub fn one_line_was_hit() -> Int {
///   file("src/a.gleam", [
///     LineCoverage(line: 1, calls: 3),
///     LineCoverage(line: 2, calls: 0),
///   ])
///   |> count_hit_lines()
///   // -> 1
/// }
/// ```
pub fn count_hit_lines(file file: FileCoverage) -> Int {
  count(file.lines, is_hit)
}

/// Count the executable lines of a file.
///
/// Blank lines, comments and type definitions are not executable, so they
/// are not counted.
///
/// ## Example
///
/// ### Count the executable lines <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/executable_line_count.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{
///   LineCoverage, count_executable_lines, file,
/// }
///
/// pub fn two_lines_are_executable() -> Int {
///   file("src/a.gleam", [
///     LineCoverage(line: 1, calls: 3),
///     LineCoverage(line: 2, calls: 0),
///   ])
///   |> count_executable_lines()
///   // -> 2
/// }
/// ```
pub fn count_executable_lines(file file: FileCoverage) -> Int {
  length(file.lines)
}

/// Count the lines that ran, over every file in a report.
///
/// ## Example
///
/// ### Count the lines that ran in all files <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/total_hit_line_count.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{
///   LineCoverage, count_total_hit_lines, file, new,
/// }
///
/// pub fn hit_lines_in_all_files() -> Int {
///   let cart_file =
///     file("src/app/cart.gleam", [
///       LineCoverage(line: 3, calls: 1),
///       LineCoverage(line: 4, calls: 0),
///     ])
///   let types_file =
///     file("src/app/types.gleam", [LineCoverage(line: 1, calls: 2)])
///   new([cart_file, types_file])
///   |> count_total_hit_lines()
///   // -> 2
/// }
/// ```
pub fn count_total_hit_lines(report report: CoverageReport) -> Int {
  fold(report.files, 0, add_hit_lines)
}

/// Count the executable lines, over every file in a report.
///
/// ## Example
///
/// ### Count the executable lines in all files <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/report/total_executable_line_count.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/report.{
///   LineCoverage, count_total_executable_lines, file, new,
/// }
///
/// pub fn executable_lines_in_all_files() -> Int {
///   let cart_file =
///     file("src/app/cart.gleam", [
///       LineCoverage(line: 3, calls: 1),
///       LineCoverage(line: 4, calls: 0),
///     ])
///   let types_file =
///     file("src/app/types.gleam", [LineCoverage(line: 1, calls: 2)])
///   new([cart_file, types_file])
///   |> count_total_executable_lines()
///   // -> 3
/// }
/// ```
pub fn count_total_executable_lines(report report: CoverageReport) -> Int {
  fold(report.files, 0, add_executable_lines)
}

fn compare_lines(left: LineCoverage, right: LineCoverage) -> Order {
  compare(left.line, right.line)
}

fn compare_ranges(left: IgnoredRange, right: IgnoredRange) -> Order {
  compare(left.first_line, right.first_line)
}

fn is_missed(line: LineCoverage) -> Bool {
  line.calls == 0
}

fn get_line_number(line: LineCoverage) -> Int {
  line.line
}

fn join_ranges(
  numbers: List(Int),
  open_range: Option(#(Int, Int)),
  ranges_reversed: List(#(Int, Int)),
) -> List(#(Int, Int)) {
  case numbers, open_range {
    [], None -> reverse(ranges_reversed)
    [], Some(range) -> reverse([range, ..ranges_reversed])
    [number, ..rest], None -> join_ranges(rest, Some(#(number, number)), [])
    [number, ..rest], Some(#(first, last)) if number == last + 1 ->
      join_ranges(rest, Some(#(first, number)), ranges_reversed)
    [number, ..rest], Some(range) ->
      join_ranges(rest, Some(#(number, number)), [range, ..ranges_reversed])
  }
}

fn is_hit(line: LineCoverage) -> Bool {
  line.calls > 0
}

fn add_hit_lines(total: Int, file: FileCoverage) -> Int {
  total + count_hit_lines(file)
}

fn add_executable_lines(total: Int, file: FileCoverage) -> Int {
  total + count_executable_lines(file)
}
