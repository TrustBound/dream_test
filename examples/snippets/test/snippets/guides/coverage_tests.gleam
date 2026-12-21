//// The tests of the outputs that the guide on coverage shows. Each test
//// runs a real coverage run in a child VM, while no other snippet test
//// measures coverage.

import dream_test/file.{error_to_string, read}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe}
import gleam/result.{map, map_error, try}
import snippets_child_vm.{it_runs_in_child_vm_with_coverage_lock}
import snippets_outputs.{child_output_with_coverage}

pub fn tests() -> TestSuite {
  describe("Guide: coverage", [
    it_runs_in_child_vm_with_coverage_lock(
      "the first coverage run prints the table",
      fn() {
        // Act
        let run =
          child_output_with_coverage(
            "snippets/coverage/guide_coverage_first",
            "main",
          )

        // Assert
        run
        |> should
        |> match_equal(expected(0, "guide_coverage_first", Ok("")))
        |> require_match("expected test/outputs/guide_coverage_first.txt")
      },
    ),
    it_runs_in_child_vm_with_coverage_lock(
      "a total below the minimum fails the run",
      fn() {
        // Act
        let run =
          child_output_with_coverage(
            "snippets/coverage/guide_coverage_gate",
            "main",
          )

        // Assert
        run
        |> should
        |> match_equal(expected(
          1,
          "guide_coverage_gate",
          snippets_outputs.expected("guide_coverage_gate_error"),
        ))
        |> require_match(
          "expected test/outputs/guide_coverage_gate.txt and guide_coverage_gate_error.txt",
        )
      },
    ),
    it_runs_in_child_vm_with_coverage_lock(
      "the exclusions make the run pass and write the JSON summary",
      fn() {
        // Act
        let run =
          child_output_with_coverage(
            "snippets/coverage/guide_coverage_excluded",
            "main",
          )
        let summary =
          read("build/coverage/guide_coverage.json")
          |> map_error(error_to_string)

        // Assert
        #(run, summary)
        |> should
        |> match_equal(#(
          expected(0, "guide_coverage_excluded", Ok("")),
          snippets_outputs.expected("guide_coverage_json"),
        ))
        |> require_match(
          "expected test/outputs/guide_coverage_excluded.txt and guide_coverage_json.txt",
        )
      },
    ),
  ])
}

fn expected(
  status: Int,
  output_name: String,
  error_output: Result(String, String),
) -> Result(#(Int, String, String), String) {
  use output <- try(snippets_outputs.expected(output_name))
  use error_text <- map(error_output)
  #(status, output, error_text)
}
