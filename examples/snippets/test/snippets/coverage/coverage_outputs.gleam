import dream_test/coverage.{
  get_lcov_file, new, omit_lcov, set_cobertura_path, set_html_file,
  set_html_path, set_json_path, set_lcov_path, set_markdown_path,
}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/option.{None, Some}

pub fn tests() {
  describe("Coverage output files", [
    it("writes LCOV to the chosen path", fn() {
      // Act
      let actual_value =
        coverage_config()
        |> get_lcov_file()

      // Assert
      actual_value
      |> should
      |> match_equal(Some("build/coverage/app.info"))
      |> require_match("the LCOV path should be build/coverage/app.info")
    }),
    it("writes no LCOV file with no_lcov", fn() {
      // Act
      let actual_value =
        table_only_config()
        |> get_lcov_file()

      // Assert
      actual_value
      |> should
      |> match_equal(None)
      |> require_match("no_lcov should turn LCOV off")
    }),
  ])
}

fn coverage_config() {
  new()
  |> set_lcov_path("build/coverage/app.info")
  |> set_json_path("build/coverage/coverage.json")
  |> set_cobertura_path("build/coverage/cobertura.xml")
  |> set_markdown_path("build/coverage/coverage.md")
  |> set_html_path("build/coverage/html")
  |> set_html_file("build/coverage/all.html")
}

fn table_only_config() {
  new()
  |> omit_lcov()
}
