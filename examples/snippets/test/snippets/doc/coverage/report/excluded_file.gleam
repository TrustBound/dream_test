import dream_test/coverage_reports/report.{type ExcludedFile, excluded_file}
import gleam/option.{Some}

pub fn generated_database_file() -> ExcludedFile {
  excluded_file(
    source_path: "src/app/generated/db.gleam",
    pattern: "src/app/generated/**",
    reason: Some("generated code"),
  )
}
