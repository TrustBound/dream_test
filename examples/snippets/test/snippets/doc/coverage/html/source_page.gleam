import dream_test/coverage/html.{source_page}
import dream_test/coverage/report.{LineCoverage, file}

pub fn source_page_of_file() -> String {
  file("src/a.gleam", [LineCoverage(line: 1, calls: 2)])
  |> source_page(source: "pub fn a() { 1 }\n")
  // -> "<!DOCTYPE html>\n<html lang=\"en\">\n..."
}
