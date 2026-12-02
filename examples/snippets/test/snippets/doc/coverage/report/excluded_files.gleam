import dream_test/coverage/report.{
  type ExcludedFile, add_excluded_files, excluded_file, excluded_files, new,
}
import gleam/option.{None}

pub fn excluded_files_of_report() -> List(ExcludedFile) {
  let generated_file =
    excluded_file(
      source_path: "src/app/generated/db.gleam",
      pattern: "src/app/generated/**",
      reason: None,
    )
  new([])
  |> add_excluded_files([generated_file])
  |> excluded_files()
  // -> [generated_file]
}
