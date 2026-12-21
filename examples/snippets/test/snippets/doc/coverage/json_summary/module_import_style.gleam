import dream_test/coverage_reports/json_summary.{
  type Options, options, set_minimum_percent,
}

pub fn eighty_percent_minimum() -> Options {
  options()
  |> set_minimum_percent(80.0)
}
