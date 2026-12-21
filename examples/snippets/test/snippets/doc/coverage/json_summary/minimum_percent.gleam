import dream_test/coverage_reports/json_summary.{
  type Options, options, set_minimum_percent,
}

pub fn total_minimum_of_eighty() -> Options {
  options()
  |> set_minimum_percent(80.0)
}
