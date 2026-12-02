import dream_test/coverage/json_summary.{type Options, minimum_percent, options}

pub fn total_minimum_of_eighty() -> Options {
  options()
  |> minimum_percent(80.0)
}
