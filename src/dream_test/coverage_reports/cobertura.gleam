//// Coverage as Cobertura XML.
////
//// GitLab, Jenkins and Azure DevOps read Cobertura XML to show coverage in
//// merge requests and build pages. `coverage.set_cobertura_path` writes this
//// XML to a file when coverage finishes. Call `render` yourself to get the
//// text without a file.
////
//// ### Write the Cobertura XML to a file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/cobertura/module.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/coverage.{type CoverageConfig, new, set_cobertura_path}
////
//// pub fn write_cobertura_xml() -> CoverageConfig {
////   new()
////   |> set_cobertura_path("build/coverage/cobertura.xml")
//// }
//// ```
////
//// ## Shape
////
//// The XML follows the `coverage-04.dtd` shape:
////
//// - `<sources>` holds one `<source>.</source>`, the project root.
//// - Each `filename` is the source path relative to the project root, for
////   example `src/app/cart.gleam`. A CI tool joins it to the source to find
////   the file.
//// - Each directory is a `<package>`, sorted by directory. Its name is the directory with `/`
////   changed to `.`, for example `src.app`.
//// - Each source file is a `<class>`. Its name is the file name.
//// - Each executable line is a `<line>` with its `hits`.
//// - Rates have four decimal places and round down. Branch counts are `0`,
////   because coverage measures lines only.
////
//// ## Import Style
////
//// ### Import the Cobertura module <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/cobertura/module_import_style.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/coverage_reports/cobertura.{render}
//// import dream_test/coverage_reports/report.{new}
////
//// pub fn empty_report_xml() -> String {
////   render(report: new([]), timestamp: 0)
//// }
//// ```

import dream_test/coverage_reports/report.{
  type CoverageReport, type FileCoverage, type LineCoverage,
  count_executable_lines, count_hit_lines, count_total_executable_lines,
  count_total_hit_lines, get_source_path, lines, new,
}
import dream_test/coverage_reports/text.{format_safe_markup}
import gleam/int.{to_string}
import gleam/list.{chunk, length, map, sort, unique}
import gleam/order.{type Order, break_tie}
import gleam/string.{compare, concat, join, pad_start, replace}

/// Render a coverage report as Cobertura XML.
///
/// ## Parameters
///
/// - `report`: the report to render
/// - `timestamp`: the `timestamp` attribute, in milliseconds since the Unix
///   epoch. `coverage.finish` gives the time it writes the file.
///
/// ## Returns
///
/// The XML document, with a newline at the end.
///
/// ## Example
///
/// ### Render a report as Cobertura XML <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/cobertura/render.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/cobertura.{render}
/// import dream_test/coverage_reports/report.{LineCoverage, file, new}
///
/// pub fn half_covered_xml() -> String {
///   new([
///     file("src/a.gleam", [
///       LineCoverage(line: 1, calls: 1),
///       LineCoverage(line: 2, calls: 0),
///     ]),
///   ])
///   |> render(timestamp: 0)
///   // -> <?xml version="1.0" ?>
///   //    <!DOCTYPE coverage SYSTEM "http://cobertura.sourceforge.net/xml/coverage-04.dtd">
///   //    <coverage line-rate="0.5000" branch-rate="0" lines-covered="1" lines-valid="2" branches-covered="0" branches-valid="0" complexity="0" version="dream_test" timestamp="0">
///   //      <sources>
///   //        <source>.</source>
///   //      </sources>
///   //      <packages>
///   //        <package name="src" line-rate="0.5000" branch-rate="0" complexity="0">
///   //          <classes>
///   //            <class name="a.gleam" filename="src/a.gleam" line-rate="0.5000" branch-rate="0" complexity="0">
///   //              <methods/>
///   //              <lines>
///   //                <line number="1" hits="1"/>
///   //                <line number="2" hits="0"/>
///   //              </lines>
///   //            </class>
///   //          </classes>
///   //        </package>
///   //      </packages>
///   //    </coverage>
/// }
/// ```
pub fn render(
  report coverage_report: CoverageReport,
  timestamp timestamp: Int,
) -> String {
  let hit = count_total_hit_lines(coverage_report)
  let total = count_total_executable_lines(coverage_report)
  let packages =
    coverage_report
    |> report.files()
    |> sort(compare_by_directory)
    |> chunk(directory)
    |> map(format_package)
  concat([
    "<?xml version=\"1.0\" ?>\n",
    "<!DOCTYPE coverage SYSTEM \"http://cobertura.sourceforge.net/xml/coverage-04.dtd\">\n",
    "<coverage line-rate=\"",
    get_line_rate(hit, total),
    "\" branch-rate=\"0\" lines-covered=\"",
    to_string(hit),
    "\" lines-valid=\"",
    to_string(total),
    "\" branches-covered=\"0\" branches-valid=\"0\" complexity=\"0\" version=\"dream_test\" timestamp=\"",
    to_string(timestamp),
    "\">\n",
    "  <sources>\n",
    "    <source>.</source>\n",
    "  </sources>\n",
    "  <packages>\n",
    concat(packages),
    "  </packages>\n",
    "</coverage>\n",
  ])
}

/// Sort by directory, then by path, so each directory is one package.
fn compare_by_directory(left: FileCoverage, right: FileCoverage) -> Order {
  compare(directory(left), directory(right))
  |> break_tie(compare(get_source_path(left), get_source_path(right)))
}

/// The directory part of a source path, or `.` for a file at the root.
fn directory(file: FileCoverage) -> String {
  case split_path(get_source_path(file)).0 {
    [] -> "."
    directory_segments -> join(directory_segments, "/")
  }
}

/// The file name of a source path: the part after the last `/`.
fn get_file_name(path: String) -> String {
  concat(split_path(path).1)
}

/// The directory segments, and a list that holds only the file name.
fn split_path(path: String) -> #(List(String), List(String)) {
  let segments = string.split(path, "/")
  list.split(segments, length(segments) - 1)
}

/// The files of one directory, next to each other after
/// `compare_by_directory`.
fn format_package(files: List(FileCoverage)) -> String {
  let measured = new(files)
  let hit = count_total_hit_lines(measured)
  let total = count_total_executable_lines(measured)
  // Every file of a package has the same directory, so this is one name.
  let name =
    files
    |> map(directory)
    |> unique()
    |> concat()
    |> replace("/", ".")
  concat([
    "    <package name=\"",
    format_safe_markup(name),
    "\" line-rate=\"",
    get_line_rate(hit, total),
    "\" branch-rate=\"0\" complexity=\"0\">\n",
    "      <classes>\n",
    concat(map(files, format_class)),
    "      </classes>\n",
    "    </package>\n",
  ])
}

fn format_class(file: FileCoverage) -> String {
  let path = get_source_path(file)
  let name = get_file_name(path)
  concat([
    "        <class name=\"",
    format_safe_markup(name),
    "\" filename=\"",
    format_safe_markup(path),
    "\" line-rate=\"",
    get_line_rate(count_hit_lines(file), count_executable_lines(file)),
    "\" branch-rate=\"0\" complexity=\"0\">\n",
    "          <methods/>\n",
    "          <lines>\n",
    concat(map(lines(file), format_line)),
    "          </lines>\n",
    "        </class>\n",
  ])
}

fn format_line(line: LineCoverage) -> String {
  "            <line number=\""
  <> to_string(line.line)
  <> "\" hits=\""
  <> to_string(line.calls)
  <> "\"/>\n"
}

/// `hit / total` with four decimal places, rounded down. No executable
/// lines gives `1.0000`, because no line was missed.
fn get_line_rate(hit: Int, total: Int) -> String {
  case total {
    0 -> "1.0000"
    _ -> format_ten_thousandths_text(hit * 10_000 / total)
  }
}

fn format_ten_thousandths_text(value: Int) -> String {
  to_string(value / 10_000)
  <> "."
  <> pad_start(to_string(value % 10_000), to: 4, with: "0")
}
