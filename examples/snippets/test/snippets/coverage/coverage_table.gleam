import dream_test/coverage.{
  color, hide_complete, hides_complete, new, show_missing, sort_by_coverage,
  sorts_by_coverage, uses_color,
}
import dream_test/matchers.{be_true, or_fail_with, should}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("Coverage table options", [
    it("prints in colour", fn() {
      coverage_config()
      |> uses_color()
      |> should
      |> be_true()
      |> or_fail_with("color should be on")
    }),
    it("lists the lowest coverage first", fn() {
      coverage_config()
      |> sorts_by_coverage()
      |> should
      |> be_true()
      |> or_fail_with("sort_by_coverage should be on")
    }),
    it("hides complete files", fn() {
      coverage_config()
      |> hides_complete()
      |> should
      |> be_true()
      |> or_fail_with("hide_complete should be on")
    }),
  ])
}

fn coverage_config() {
  new()
  |> show_missing()
  |> color()
  |> sort_by_coverage()
  |> hide_complete()
}
