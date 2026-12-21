import dream_test/coverage_reports/text.{format_file_count}

pub fn two_files() -> String {
  format_file_count(2)
  // -> "2 files"
}
