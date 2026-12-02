import dream_test/coverage/report.{excluded_file, excluded_pattern}
import gleam/option.{None}

pub fn excluded_pattern_is_generated_folder() -> String {
  excluded_file(
    source_path: "src/app/generated/db.gleam",
    pattern: "src/app/generated/**",
    reason: None,
  )
  |> excluded_pattern()
  // -> "src/app/generated/**"
}
