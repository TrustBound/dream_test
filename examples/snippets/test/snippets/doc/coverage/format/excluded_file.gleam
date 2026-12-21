import dream_test/coverage_reports/report.{excluded_file}
import dream_test/coverage_reports/text.{format_excluded_file}
import gleam/option.{Some}

pub fn generated_file_text() -> String {
  excluded_file(
    source_path: "src/app/generated/db.gleam",
    pattern: "src/app/generated/**",
    reason: Some("generated code"),
  )
  |> format_excluded_file()
  // -> "excluded: matches src/app/generated/** (generated code)"
}
