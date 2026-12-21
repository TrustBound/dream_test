import dream_test/coverage.{is_sorted_by_coverage, new, sort_by_coverage}

pub fn sort_by_coverage_is_on() -> Bool {
  new()
  |> sort_by_coverage()
  |> is_sorted_by_coverage()
  // -> True
}
