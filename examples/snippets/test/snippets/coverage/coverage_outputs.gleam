import dream_test/coverage.{
  cobertura_path, html_file, html_path, json_path, lcov_file, lcov_path,
  markdown_path, new, no_lcov,
}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/unit.{describe, it}
import gleam/option.{None, Some}

pub fn tests() {
  describe("Coverage output files", [
    it("writes LCOV to the chosen path", fn() {
      coverage_config()
      |> lcov_file()
      |> should
      |> be_equal(Some("build/coverage/app.info"))
      |> or_fail_with("the LCOV path should be build/coverage/app.info")
    }),
    it("writes no LCOV file with no_lcov", fn() {
      table_only_config()
      |> lcov_file()
      |> should
      |> be_equal(None)
      |> or_fail_with("no_lcov should turn LCOV off")
    }),
  ])
}

fn coverage_config() {
  new()
  |> lcov_path("build/coverage/app.info")
  |> json_path("build/coverage/coverage.json")
  |> cobertura_path("build/coverage/cobertura.xml")
  |> markdown_path("build/coverage/coverage.md")
  |> html_path("build/coverage/html")
  |> html_file("build/coverage/all.html")
}

fn table_only_config() {
  new()
  |> no_lcov()
}
