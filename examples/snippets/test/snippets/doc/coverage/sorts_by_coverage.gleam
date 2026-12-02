import dream_test/coverage.{new, sort_by_coverage, sorts_by_coverage}

pub fn sort_by_coverage_is_on() -> Bool {
  new()
  |> sort_by_coverage()
  |> sorts_by_coverage()
  // -> True
}
