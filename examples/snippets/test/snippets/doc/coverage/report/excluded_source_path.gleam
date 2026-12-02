import dream_test/coverage/report.{excluded_file, excluded_source_path}
import gleam/option.{None}

pub fn excluded_path_is_generated_database() -> String {
  excluded_file(
    source_path: "src/app/generated/db.gleam",
    pattern: "src/app/generated/**",
    reason: None,
  )
  |> excluded_source_path()
  // -> "src/app/generated/db.gleam"
}
