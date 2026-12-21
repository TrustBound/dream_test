//// Coverage as HTML: an index and one page per source file, or one
//// combined page.
////
//// `coverage.set_html_path` writes the index and the source pages to a
//// directory when coverage finishes. Open `index.html` in a browser.
//// `coverage.set_html_file` writes the combined page to one file. Either or
//// both can be on. Call the functions here yourself to build the pages in
//// a custom pipeline, for example to serve them from a development server.
////
//// ### Write the HTML pages to files <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/html/module.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/coverage.{
////   type CoverageConfig, new, set_html_file, set_html_path,
//// }
////
//// pub fn write_html_pages() -> CoverageConfig {
////   new()
////   |> set_html_path("build/coverage/html")
////   |> set_html_file("build/coverage/all.html")
//// }
//// ```
////
//// ## Pages
////
//// - `index.html` has a row per file like the coverage table: lines, cover,
////   missing lines and ignored lines. Excluded files have a row with their
////   pattern and reason. A `Total` row and the `Excluded:` summary follow.
////   Each file name links to its page.
//// - Each source page shows every line of the source with its line number
////   and hit count. A row has the class `hit`, `missed`, `not-executable` or
////   `ignored`. An ignored row has a `title` with its reason, and the page
////   lists the ignored ranges above the source.
//// - The combined page has the same table as `index.html`, then the same
////   annotated source of each file, in the order of the table. Each file is
////   in a `<section>` with an `id`, and each file name in the table links to
////   its section.
////
//// The pages are self-contained: the CSS is inline, there is no JavaScript
//// and nothing loads from another place. The colours follow the light or
//// dark setting of the browser. The `Cover` cell is green at `100.0%`,
//// yellow from `50.0%` and red below `50.0%`. Every path, reason and source
//// line is escaped.
////
//// ## Page paths
////
//// A source page is at `files/<source path>.html` in the directory, for
//// example `files/src/app/cart.gleam.html`. Letters, digits, `.`, `_` and
//// `-` stay as they are. Each other character becomes `~` and the two hex
//// digits of each of its UTF-8 bytes, for example a space becomes `~20`. A
//// `.` or `..` part, a folder part that ends in `.html`, and an empty part
//// (from a path that starts with `/`) are changed too, so no two source
//// paths get the same page, and no page leaves the `files` folder.
////
//// ## Section ids
////
//// The `id` of a section on the combined page is `file-` and the source
//// path, with the same character rule as page paths. A `/` also becomes
//// `~2F`. For example, `src/app/my cart.gleam` has the id
//// `file-src~2Fapp~2Fmy~20cart.gleam`. A `~` in a path becomes `~7E`, so
//// no two source paths get the same id.
////
//// ## Available Functions
////
//// | Category  | Functions                         |
//// |-----------|-----------------------------------|
//// | **Pages** | `index`, `format_source_page`, `combined` |
//// | **Paths** | `get_page_path`                       |
////
//// ## Import Style
////
//// ### Import the HTML module <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/html/module_import_style.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_test/coverage_reports/html.{get_page_path}
////
//// pub fn page_of_cart_file() -> String {
////   get_page_path("src/app/cart.gleam")
////   // -> "files/src/app/cart.gleam.html"
//// }
//// ```

import dream_test/coverage_reports/report.{
  type CoverageReport, type ExcludedFile, type FileCoverage, type IgnoredRange,
  type LineCoverage, count_executable_lines, count_hit_lines,
  count_total_executable_lines, count_total_hit_lines, get_excluded_files,
  get_excluded_source_path, get_ignored_first_line, get_ignored_last_line,
  get_ignored_ranges, get_ignored_reason, get_source_path,
}
import dream_test/coverage_reports/text.{
  format_excluded_file, format_ignored_range, format_line_counts,
  format_missed_lines, format_safe_markup, percent,
}
import gleam/dict.{type Dict, from_list, get, insert, new}
import gleam/int.{max, to_base16, to_string}
import gleam/list.{append, fold, length, map, reverse, take}
import gleam/option.{type Option, None, Some}
import gleam/result.{unwrap}
import gleam/string.{
  concat, drop_end, ends_with, from_utf_codepoints, join, pad_start, repeat,
  to_utf_codepoints, utf_codepoint_to_int,
}

/// Where a file name in the summary table links to: its own page next to
/// the index, or its section on the combined page.
type FileLinks {
  PageLinks
  SectionLinks
}

// =============================================================================
// Source pages
// =============================================================================

/// What a source page knows about each line: the hit count of each
/// executable line, and the reason of each ignored line.
type SourcePage {
  SourcePage(calls: Dict(Int, Int), ignored: Dict(Int, Option(String)))
}

const style_rules = [
  ":root { color-scheme: light dark; --text: #1f2328; --background: #ffffff; --border: #d0d7de; --muted: #59636e; --hit: #dafbe1; --missed: #ffebe9; --ignored: #eaeef2; --complete: #1a7f37; --partial: #9a6700; --low: #cf222e; }",
  "@media (prefers-color-scheme: dark) { :root { --text: #e6edf3; --background: #0d1117; --border: #30363d; --muted: #9198a1; --hit: #12261e; --missed: #301418; --ignored: #1c2128; --complete: #3fb950; --partial: #d29922; --low: #f85149; } }",
  "body { margin: 16px; font-family: system-ui, sans-serif; color: var(--text); background: var(--background); }",
  "a { color: inherit; }",
  "table { border-collapse: collapse; }",
  "th, td { padding: 2px 8px; border-bottom: 1px solid var(--border); text-align: left; vertical-align: top; }",
  ".number { text-align: right; }",
  ".complete { color: var(--complete); }",
  ".partial { color: var(--partial); }",
  ".low { color: var(--low); }",
  ".source td { border-bottom: 0; font-family: ui-monospace, monospace; white-space: pre; }",
  ".source td.number { color: var(--muted); }",
  "tr.hit { background: var(--hit); }",
  "tr.missed { background: var(--missed); }",
  "tr.ignored { background: var(--ignored); }",
]

/// Render the index page of a coverage report.
///
/// ## Parameters
///
/// - `report`: the report to render
///
/// ## Returns
///
/// A complete HTML document. Each file name links to `get_page_path` of that
/// file, relative to the index.
///
/// ## Example
///
/// ### Render the index page <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/html/index.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/html.{index}
/// import dream_test/coverage_reports/report.{LineCoverage, file, new}
///
/// pub fn index_page() -> String {
///   new([
///     file("src/a.gleam", [LineCoverage(line: 1, calls: 1)]),
///   ])
///   |> index()
///   // -> "<!DOCTYPE html>\n<html lang=\"en\">\n..."
/// }
/// ```
pub fn index(report coverage_report: CoverageReport) -> String {
  document(title: "Coverage", body: [
    "<h1>Coverage</h1>\n",
    format_summary_table(coverage_report, PageLinks),
  ])
}

/// Render the combined page of a coverage report: the table of the index,
/// then the annotated source of every file, on one page.
///
/// ## Parameters
///
/// - `report`: the report to render
/// - `sources`: the text of each source file, by its source path from
///   `report.get_source_path`. A file that is not in `sources` is shown with
///   no source text, so each line has only its number and hit count.
///
/// ## Returns
///
/// A complete HTML document. Each file name in the table links to the
/// section of that file on the same page. The module docs list how the
/// section ids are made.
///
/// ## Example
///
/// ### Render one page with all files <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/html/combined.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/html.{combined}
/// import dream_test/coverage_reports/report.{LineCoverage, file, new}
/// import gleam/dict.{from_list}
///
/// pub fn combined_page() -> String {
///   let coverage_report =
///     new([
///       file("src/a.gleam", [LineCoverage(line: 1, calls: 1)]),
///     ])
///   combined(
///     report: coverage_report,
///     sources: from_list([#("src/a.gleam", "pub fn a() { 1 }\n")]),
///   )
///   // -> "<!DOCTYPE html>\n<html lang=\"en\">\n..."
/// }
/// ```
pub fn combined(
  report coverage_report: CoverageReport,
  sources sources: Dict(String, String),
) -> String {
  document(title: "Coverage", body: [
    "<h1>Coverage</h1>\n",
    format_summary_table(coverage_report, SectionLinks),
    format_file_sections(report.files(coverage_report), sources, []),
  ])
}

/// Render the page of one source file.
///
/// ## Parameters
///
/// - `file`: the coverage of the file, from `report.files`
/// - `source`: the text of the source file
///
/// ## Returns
///
/// A complete HTML document with a link back to the index, the counts of
/// the file, its ignored ranges, and a row per source line. When the
/// coverage names a line after the last line of `source`, that line is
/// shown with no text.
///
/// ## Example
///
/// ### Render the page of one file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/html/source_page.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/html.{format_source_page}
/// import dream_test/coverage_reports/report.{LineCoverage, file}
///
/// pub fn source_page_of_file() -> String {
///   file("src/a.gleam", [LineCoverage(line: 1, calls: 2)])
///   |> format_source_page(source: "pub fn a() { 1 }\n")
///   // -> "<!DOCTYPE html>\n<html lang=\"en\">\n..."
/// }
/// ```
pub fn format_source_page(
  file file: FileCoverage,
  source source: String,
) -> String {
  let source_path = get_source_path(file)
  document(title: source_path <> " - Coverage", body: [
    "<p><a href=\"",
    format_index_link(source_path),
    "\">All files</a></p>\n",
    get_annotated_source(file, source, "h1"),
  ])
}

/// The path of the page of a source file, relative to the HTML directory.
///
/// The index links to this path, and `coverage.set_html_path` writes each
/// source page here. The module docs list how the path is made safe.
///
/// ## Parameters
///
/// - `source_path`: the source path, from `report.get_source_path`
///
/// ## Returns
///
/// The page path, for example `files/src/app/cart.gleam.html`.
///
/// ## Example
///
/// ### Find the page path of a file <a href="https://github.com/TrustBound/dream_test/blob/4.0.0/examples/snippets/test/snippets/doc/coverage/html/page_path.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_test/coverage_reports/html.{get_page_path}
///
/// pub fn page_path_with_space() -> String {
///   get_page_path("src/app/my cart.gleam")
///   // -> "files/src/app/my~20cart.gleam.html"
/// }
/// ```
pub fn get_page_path(source_path source_path: String) -> String {
  let parts = string.split(source_path, "/")
  let #(folders, file_name) = list.split(parts, length(parts) - 1)
  let encoded =
    append(map(folders, serialize_folder), map(file_name, serialize_part))
  "files/" <> join(encoded, "/") <> ".html"
}

fn format_file_sections(
  files: List(FileCoverage),
  sources: Dict(String, String),
  sections_reversed: List(String),
) -> String {
  case files {
    [] -> concat(reverse(sections_reversed))
    [file, ..rest] ->
      format_file_sections(rest, sources, [
        format_file_section(file, sources),
        ..sections_reversed
      ])
  }
}

fn format_file_section(
  file: FileCoverage,
  sources: Dict(String, String),
) -> String {
  let source_path = get_source_path(file)
  let source = unwrap(get(sources, source_path), "")
  "<section id=\""
  <> get_section_id(source_path)
  <> "\">\n"
  <> get_annotated_source(file, source, "h2")
  <> "</section>\n"
}

/// The id of the section of a source file on the combined page.
fn get_section_id(source_path: String) -> String {
  "file-" <> serialize_characters(source_path)
}

fn format_file_link(links: FileLinks, source_path: String) -> String {
  case links {
    PageLinks -> get_page_path(source_path)
    SectionLinks -> "#" <> get_section_id(source_path)
  }
}

/// The table of files with a total row, and the summary of excluded files.
fn format_summary_table(
  coverage_report: CoverageReport,
  links: FileLinks,
) -> String {
  let hit = count_total_hit_lines(coverage_report)
  let total = count_total_executable_lines(coverage_report)
  concat([
    "<table>\n",
    "<thead><tr><th>File</th><th class=\"number\">Lines</th><th class=\"number\">Cover</th><th>Missing</th><th>Excluded</th></tr></thead>\n",
    "<tbody>\n",
    format_file_rows(report.files(coverage_report), links, []),
    concat(map(get_excluded_files(coverage_report), format_excluded_file_row)),
    "</tbody>\n",
    "<tfoot>",
    row([
      cell("Total", ""),
      format_counts_cell(hit, total),
      format_percent_cell(hit, total),
      cell("", ""),
      cell("", ""),
    ]),
    "</tfoot>\n",
    "</table>\n",
    format_excluded_summary(coverage_report),
  ])
}

/// The heading, the counts, the ignored ranges and the source rows of one
/// file. `heading` is the tag of the heading, for example `h1`.
fn get_annotated_source(
  file: FileCoverage,
  source: String,
  heading: String,
) -> String {
  let source_path = get_source_path(file)
  let hit = count_hit_lines(file)
  let total = count_executable_lines(file)
  let page =
    SourcePage(
      calls: from_list(map(report.lines(file), get_line_entry)),
      ignored: fold(get_ignored_ranges(file), new(), add_range),
    )
  let source_lines = get_source_lines(source)
  let line_count =
    fold(report.lines(file), length(source_lines), format_max_line)
  concat([
    "<" <> heading <> ">",
    format_safe_markup(source_path),
    "</" <> heading <> ">\n",
    "<p>Lines: ",
    format_line_counts(hit: hit, total: total),
    ". Cover: <span class=\"",
    format_percent_class(hit, total),
    "\">",
    percent(hit: hit, total: total),
    "</span>.</p>\n",
    get_ignored_summary(get_ignored_ranges(file)),
    "<table class=\"source\">\n",
    "<thead><tr><th class=\"number\">Line</th><th class=\"number\">Hits</th><th>Source</th></tr></thead>\n",
    "<tbody>\n",
    format_source_rows(page, source_lines, 1, line_count, []),
    "</tbody>\n",
    "</table>\n",
  ])
}

// =============================================================================
// Summary table
// =============================================================================

fn format_file_rows(
  files: List(FileCoverage),
  links: FileLinks,
  rows_reversed: List(String),
) -> String {
  case files {
    [] -> concat(reverse(rows_reversed))
    [file, ..rest] ->
      format_file_rows(rest, links, [
        format_file_row(file, links),
        ..rows_reversed
      ])
  }
}

fn format_file_row(file: FileCoverage, links: FileLinks) -> String {
  let source_path = get_source_path(file)
  let hit = count_hit_lines(file)
  let total = count_executable_lines(file)
  row([
    "<td><a href=\""
      <> format_safe_markup(format_file_link(links, source_path))
      <> "\">"
      <> format_safe_markup(source_path)
      <> "</a></td>",
    format_counts_cell(hit, total),
    format_percent_cell(hit, total),
    cell(join(format_missed_lines(file), ", "), ""),
    cell(join(map(get_ignored_ranges(file), format_ignored_range), ", "), ""),
  ])
}

fn format_excluded_file_row(file: ExcludedFile) -> String {
  row([
    cell(get_excluded_source_path(file), ""),
    cell("", ""),
    cell("", ""),
    cell("", ""),
    cell(format_excluded_file(file), ""),
  ])
}

fn format_counts_cell(hit: Int, total: Int) -> String {
  cell(format_line_counts(hit: hit, total: total), "number")
}

fn format_percent_cell(hit: Int, total: Int) -> String {
  cell(
    percent(hit: hit, total: total),
    "number " <> format_percent_class(hit, total),
  )
}

/// Green at 100%, yellow from 50%, red below 50%. A file with no executable
/// lines counts as fully covered.
fn format_percent_class(hit: Int, total: Int) -> String {
  case hit == total, hit * 2 >= total {
    True, _ -> "complete"
    False, True -> "partial"
    False, False -> "low"
  }
}

fn format_excluded_summary(coverage_report: CoverageReport) -> String {
  case text.format_excluded_summary(coverage_report) {
    Some(summary) -> "<p>" <> format_safe_markup(summary) <> "</p>\n"
    None -> ""
  }
}

fn row(cells: List(String)) -> String {
  "<tr>" <> concat(cells) <> "</tr>\n"
}

fn cell(text: String, class: String) -> String {
  "<td"
  <> get_class_attribute(class)
  <> ">"
  <> format_safe_markup(text)
  <> "</td>"
}

fn get_class_attribute(class: String) -> String {
  case class {
    "" -> ""
    _ -> " class=\"" <> class <> "\""
  }
}

fn get_line_entry(line: LineCoverage) -> #(Int, Int) {
  #(line.line, line.calls)
}

fn add_range(
  ignored: Dict(Int, Option(String)),
  range: IgnoredRange,
) -> Dict(Int, Option(String)) {
  add_range_lines(
    ignored,
    get_ignored_first_line(range),
    get_ignored_last_line(range),
    get_ignored_reason(range),
  )
}

fn add_range_lines(
  ignored: Dict(Int, Option(String)),
  line_number: Int,
  last_line: Int,
  reason: Option(String),
) -> Dict(Int, Option(String)) {
  case line_number > last_line {
    True -> ignored
    False ->
      add_range_lines(
        insert(ignored, line_number, reason),
        line_number + 1,
        last_line,
        reason,
      )
  }
}

/// The lines of the source. A newline at the end does not start a line.
fn get_source_lines(source: String) -> List(String) {
  let lines = string.split(source, "\n")
  case ends_with(source, "\n") {
    True -> take(lines, length(lines) - 1)
    False -> lines
  }
}

fn format_max_line(line_count: Int, line: LineCoverage) -> Int {
  max(line_count, line.line)
}

fn format_index_link(source_path: String) -> String {
  let depth = length(string.split(get_page_path(source_path), "/")) - 1
  repeat("../", depth) <> "index.html"
}

fn get_ignored_summary(ranges: List(IgnoredRange)) -> String {
  case ranges {
    [] -> ""
    _ ->
      "<p>Ignored: "
      <> format_safe_markup(join(map(ranges, format_ignored_range), ", "))
      <> "</p>\n"
  }
}

fn format_source_rows(
  page: SourcePage,
  lines: List(String),
  line_number: Int,
  line_count: Int,
  rows_reversed: List(String),
) -> String {
  case line_number > line_count, lines {
    True, _ -> concat(reverse(rows_reversed))
    False, [text, ..rest] ->
      format_source_rows(page, rest, line_number + 1, line_count, [
        format_source_row(page, line_number, text),
        ..rows_reversed
      ])
    False, [] ->
      format_source_rows(page, [], line_number + 1, line_count, [
        format_source_row(page, line_number, ""),
        ..rows_reversed
      ])
  }
}

fn format_source_row(
  page: SourcePage,
  line_number: Int,
  text: String,
) -> String {
  let #(attributes, count) = get_line_state(page, line_number)
  "<tr"
  <> attributes
  <> "><td class=\"number\">"
  <> to_string(line_number)
  <> "</td><td class=\"number\">"
  <> count
  <> "</td><td>"
  <> format_safe_markup(text)
  <> "</td></tr>\n"
}

/// The row attributes and the hit count text of one line.
fn get_line_state(page: SourcePage, line_number: Int) -> #(String, String) {
  case get(page.calls, line_number), get(page.ignored, line_number) {
    Ok(0), _ -> #(" class=\"missed\"", "0")
    Ok(calls), _ -> #(" class=\"hit\"", to_string(calls))
    Error(Nil), Ok(reason) -> #(
      " class=\"ignored\" title=\"" <> format_ignored_title(reason) <> "\"",
      "ignored",
    )
    Error(Nil), Error(Nil) -> #(" class=\"not-executable\"", "")
  }
}

fn format_ignored_title(reason: Option(String)) -> String {
  case reason {
    Some(text) -> "ignored: " <> format_safe_markup(text)
    None -> "ignored"
  }
}

// =============================================================================
// Shared
// =============================================================================

fn document(title title: String, body body: List(String)) -> String {
  concat([
    "<!DOCTYPE html>\n",
    "<html lang=\"en\">\n",
    "<head>\n",
    "<meta charset=\"utf-8\">\n",
    "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n",
    "<title>",
    format_safe_markup(title),
    "</title>\n",
    "<style>\n",
    join(style_rules, "\n"),
    "\n</style>\n",
    "</head>\n",
    "<body>\n",
    concat(body),
    "</body>\n",
    "</html>\n",
  ])
}

// =============================================================================
// Page paths
// =============================================================================

/// A folder part that ends in `.html` gets its last `.` escaped, so it never
/// has the name of a page.
fn serialize_folder(part: String) -> String {
  case ends_with(part, ".html") {
    True -> serialize_characters(drop_end(part, 5)) <> "~2Ehtml"
    False -> serialize_part(part)
  }
}

fn serialize_part(part: String) -> String {
  case part {
    "" -> "~"
    "." -> "~2E"
    ".." -> "~2E~2E"
    _ -> serialize_characters(part)
  }
}

fn serialize_characters(text: String) -> String {
  concat(map(to_utf_codepoints(text), serialize_codepoint))
}

fn serialize_codepoint(codepoint: UtfCodepoint) -> String {
  case is_safe_character(utf_codepoint_to_int(codepoint)) {
    True -> from_utf_codepoints([codepoint])
    False -> serialize_bytes(<<codepoint:utf8_codepoint>>, "")
  }
}

/// Letters, digits, `.`, `_` and `-`.
fn is_safe_character(code: Int) -> Bool {
  case code {
    _ if code >= 97 && code <= 122 -> True
    _ if code >= 65 && code <= 90 -> True
    _ if code >= 48 && code <= 57 -> True
    46 | 95 | 45 -> True
    _ -> False
  }
}

fn serialize_bytes(bytes: BitArray, encoded: String) -> String {
  case bytes {
    <<byte, rest:bytes>> ->
      serialize_bytes(
        rest,
        encoded <> "~" <> pad_start(to_base16(byte), to: 2, with: "0"),
      )
    _ -> encoded
  }
}
