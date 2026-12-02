import dream_test/coverage/report.{
  type CoverageReport, type FileCoverage, executable_line_count, files,
  hit_line_count, source_path,
}
import gleam/int.{to_string}
import gleam/io.{println}
import gleam/list.{each}

pub fn print_summary(coverage_report: CoverageReport) -> Nil {
  each(files(coverage_report), print_file)
}

fn print_file(file: FileCoverage) -> Nil {
  println(
    source_path(file)
    <> ": "
    <> to_string(hit_line_count(file))
    <> "/"
    <> to_string(executable_line_count(file)),
  )
}
