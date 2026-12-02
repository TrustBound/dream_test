import dream_test/coverage/json_summary.{type Options, minimum_percent, options}

pub fn eighty_percent_minimum() -> Options {
  options()
  |> minimum_percent(80.0)
}
