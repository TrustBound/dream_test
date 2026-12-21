import dream_test/coverage.{
  color, is_color_enabled, is_hiding_complete, is_sorted_by_coverage, new,
  omit_complete_files, set_show_missing, sort_by_coverage,
}
import dream_test/matchers.{match_true, require_match, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("Coverage table options", [
    it("prints in colour", fn() {
      // Act
      let actual_value =
        coverage_config()
        |> is_color_enabled()

      // Assert
      actual_value
      |> should
      |> match_true()
      |> require_match("color should be on")
    }),
    it("lists the lowest coverage first", fn() {
      // Act
      let actual_value =
        coverage_config()
        |> is_sorted_by_coverage()

      // Assert
      actual_value
      |> should
      |> match_true()
      |> require_match("sort_by_coverage should be on")
    }),
    it("hides complete files", fn() {
      // Act
      let actual_value =
        coverage_config()
        |> is_hiding_complete()

      // Assert
      actual_value
      |> should
      |> match_true()
      |> require_match("hide_complete should be on")
    }),
  ])
}

fn coverage_config() {
  new()
  |> set_show_missing()
  |> color()
  |> sort_by_coverage()
  |> omit_complete_files()
}
