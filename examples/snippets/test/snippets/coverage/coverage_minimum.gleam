import dream_test/coverage.{
  get_minimum_per_file, minimum, new, set_minimum_percent,
  set_minimum_percent_per_file,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/option.{Some}

pub fn tests() {
  describe("Coverage minimum", [
    it("keeps the total minimum", fn() {
      // Act
      let actual_value =
        coverage_config()
        |> minimum()

      // Assert
      actual_value
      |> should
      |> match_equal(Some(80.0))
      |> require_match("the total minimum should be 80.0")
    }),
    it("keeps the per-file minimum", fn() {
      // Act
      let actual_value =
        coverage_config()
        |> get_minimum_per_file()

      // Assert
      actual_value
      |> should
      |> match_equal(Some(60.0))
      |> require_match("the per-file minimum should be 60.0")
    }),
  ])
}

fn coverage_config() {
  new()
  |> set_minimum_percent(80.0)
  |> set_minimum_percent_per_file(60.0)
}
