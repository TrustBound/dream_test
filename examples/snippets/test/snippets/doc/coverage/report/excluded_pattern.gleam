import dream_test/coverage_reports/report.{excluded_file, get_excluded_pattern}
import gleam/option.{None}

pub fn excluded_pattern_is_generated_folder() -> String {
  excluded_file(
    source_path: "src/app/generated/db.gleam",
    pattern: "src/app/generated/**",
    reason: None,
  )
  |> get_excluded_pattern()
  // -> "src/app/generated/**"
}
