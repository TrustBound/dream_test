import dream_test/coverage_reports/json_summary.{
  type Options, options, set_minimum_percent_per_file,
}

pub fn file_minimum_of_fifty() -> Options {
  options()
  |> set_minimum_percent_per_file(50.0)
}
