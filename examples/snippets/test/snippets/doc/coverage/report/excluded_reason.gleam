import dream_test/coverage/report.{excluded_file, excluded_reason}
import gleam/option.{type Option, Some}

pub fn excluded_reason_is_generated_code() -> Option(String) {
  excluded_file(
    source_path: "src/app/generated/db.gleam",
    pattern: "src/app/generated/**",
    reason: Some("generated code"),
  )
  |> excluded_reason()
  // -> Some("generated code")
}
