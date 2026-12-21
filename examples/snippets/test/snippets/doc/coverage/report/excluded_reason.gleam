import dream_test/coverage_reports/report.{excluded_file, get_excluded_reason}
import gleam/option.{type Option, Some}

pub fn excluded_reason_is_generated_code() -> Option(String) {
  excluded_file(
    source_path: "src/app/generated/db.gleam",
    pattern: "src/app/generated/**",
    reason: Some("generated code"),
  )
  |> get_excluded_reason()
  // -> Some("generated code")
}
