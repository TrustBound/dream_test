import dream_test/coverage/json_summary.{
  type Options, minimum_percent_per_file, options,
}

pub fn file_minimum_of_fifty() -> Options {
  options()
  |> minimum_percent_per_file(50.0)
}
