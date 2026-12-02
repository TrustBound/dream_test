import dream_test/coverage.{
  type CoverageError, exclude_with_reason, finish, new, no_lcov,
  require_exclusion_reasons, show_excluded, shows_excluded, source_directory,
  start,
}
import dream_test/coverage/report.{type CoverageReport, files, source_path}
import dream_test/matchers.{be_equal, be_true, or_fail_with, should}
import dream_test/unit.{describe, it}
import gleam/list
import gleam/result.{try}
import snippets/utils/coverage_lock.{with_coverage_lock}

pub fn tests() {
  describe("Coverage exclusions", [
    it("lists what is excluded", fn() {
      coverage_config()
      |> shows_excluded()
      |> should
      |> be_true()
      |> or_fail_with("show_excluded should be on")
    }),
    it("starts and finishes with this config", fn() {
      with_coverage_lock(measure_app)
      |> result.map(measured_paths)
      |> should
      |> be_equal(Ok(["src/app/cart.gleam"]))
      |> or_fail_with("coverage should accept the config")
    }),
  ])
}

fn coverage_config() {
  new()
  |> exclude_with_reason("src/app/internal/**", "debug helpers")
  |> exclude_with_reason("src/app/generated/**", "generated code")
  |> require_exclusion_reasons()
  |> show_excluded()
}

/// Measure `src/app` with the config of the snippet.
fn measure_app() -> Result(CoverageReport, CoverageError) {
  coverage_config()
  |> source_directory("src/app")
  |> no_lcov()
  |> start()
  |> try(finish)
}

fn measured_paths(coverage_report: CoverageReport) -> List(String) {
  list.map(files(coverage_report), source_path)
}
