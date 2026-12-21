import dream_test/coverage.{
  type CoverageError, finish, is_showing_excluded, new, omit_lcov,
  omit_with_reason, require_exclusion_reasons, set_show_excluded,
  set_source_directory, start,
}
import dream_test/coverage_reports/report.{
  type CoverageReport, files, get_source_path,
}
import dream_test/matchers.{match_equal, match_true, require_match, should}
import dream_test/unit.{describe, it}
import gleam/list
import gleam/result.{try}
import snippets/utils/coverage_lock.{with_coverage_lock}

pub fn tests() {
  describe("Coverage exclusions", [
    it("lists what is excluded", fn() {
      // Act
      let actual_value =
        coverage_config()
        |> is_showing_excluded()

      // Assert
      actual_value
      |> should
      |> match_true()
      |> require_match("show_excluded should be on")
    }),
    it("starts and finishes with this config", fn() {
      // Act
      let actual_value =
        with_coverage_lock(measure_app)
        |> result.map(measured_paths)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(["src/app/cart.gleam"]))
      |> require_match("coverage should accept the config")
    }),
  ])
}

fn coverage_config() {
  new()
  |> omit_with_reason("src/app/internal/**", "debug helpers")
  |> omit_with_reason("src/app/generated/**", "generated code")
  |> require_exclusion_reasons()
  |> set_show_excluded()
}

/// Measure `src/app` with the config of the snippet.
fn measure_app() -> Result(CoverageReport, CoverageError) {
  coverage_config()
  |> set_source_directory("src/app")
  |> omit_lcov()
  |> start()
  |> try(finish)
}

fn measured_paths(coverage_report: CoverageReport) -> List(String) {
  list.map(files(coverage_report), get_source_path)
}
