import dream_test/coverage/markdown.{render}
import dream_test/coverage/report.{
  LineCoverage, add_excluded_files, add_ignored_ranges, excluded_file, file,
  ignored_range, new,
}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/unit.{describe, it}
import gleam/option.{None, Some}
import gleam/string.{concat}

pub fn tests() {
  describe("dream_test/coverage/markdown", [
    it("renders every file, excluded file, the total and the summary", fn() {
      render(report: full_report())
      |> should
      |> be_equal(full_markdown())
      |> or_fail_with("expected the full Markdown table")
    }),
    it("renders an empty report with only the total", fn() {
      render(report: new([]))
      |> should
      |> be_equal(empty_markdown())
      |> or_fail_with("expected the empty Markdown table")
    }),
  ])
}

fn full_report() {
  new([
    file("src/app/cart.gleam", [
      LineCoverage(line: 3, calls: 2),
      LineCoverage(line: 4, calls: 0),
      LineCoverage(line: 5, calls: 0),
      LineCoverage(line: 9, calls: 0),
    ])
      |> add_ignored_ranges([
        ignored_range(
          first_line: 40,
          last_line: 44,
          reason: Some("debug | only"),
        ),
        ignored_range(first_line: 71, last_line: 71, reason: None),
      ]),
    file("src/app/types.gleam", []),
    file("src/a_b|c\\d.gleam", [LineCoverage(line: 1, calls: 1)]),
  ])
  |> add_excluded_files([
    excluded_file(
      source_path: "src/app/generated/db.gleam",
      pattern: "src/app/generated/**",
      reason: Some("`generated` <code> [x] #1 ~y"),
    ),
  ])
}

fn full_markdown() {
  concat([
    "## Coverage\n\n",
    "| File | Lines | Cover | Missing | Excluded |\n",
    "| --- | ---: | ---: | --- | --- |\n",
    "| src/app/cart.gleam | 1/4 | 25.0% | 4-5, 9 | 40-44 (debug \\| only), 71 |\n",
    "| src/app/types.gleam | 0/0 | - |  |  |\n",
    "| src/a\\_b\\|c\\\\d.gleam | 1/1 | 100.0% |  |  |\n",
    "| src/app/generated/db.gleam |  |  |  | excluded: matches src/app/generated/\\*\\* (\\`generated\\` \\<code\\> \\[x\\] \\#1 \\~y) |\n",
    "| Total | 2/5 | 40.0% |  |  |\n",
    "\nExcluded: 1 file, 6 lines in 1 file\n",
  ])
}

fn empty_markdown() {
  concat([
    "## Coverage\n\n",
    "| File | Lines | Cover | Missing | Excluded |\n",
    "| --- | ---: | ---: | --- | --- |\n",
    "| Total | 0/0 | - |  |  |\n",
  ])
}
