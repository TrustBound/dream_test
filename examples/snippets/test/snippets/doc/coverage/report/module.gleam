import dream_test/coverage_reports/report.{
  type CoverageReport, type FileCoverage, count_executable_lines,
  count_hit_lines, files, get_source_path,
}
import gleam/int.{to_string}
import gleam/io.{println}
import gleam/list.{each}

pub fn print_summary(coverage_report: CoverageReport) -> Nil {
  each(files(coverage_report), print_file)
}

fn print_file(file: FileCoverage) -> Nil {
  println(
    get_source_path(file)
    <> ": "
    <> to_string(count_hit_lines(file))
    <> "/"
    <> to_string(count_executable_lines(file)),
  )
}
