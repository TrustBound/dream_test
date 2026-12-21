import dream_test/file.{delete, error_to_string, read}
import dream_test/matchers.{match_equal, match_snapshot, require_match, should}
import dream_test/runner.{new, run, silent}
import dream_test/types
import dream_test/unit.{describe, it}
import gleam/result.{map_error, try}

pub fn tests() {
  describe("A snapshot test with no snapshot file", [
    it("passes and writes the file", fn() {
      // Arrange
      use Nil <- try(delete(new_snapshot) |> map_error(error_to_string))

      // Act
      let failed =
        new([suite_with_a_new_snapshot()])
        |> silent()
        |> run()
        |> types.failed

      // Assert
      #(failed, read(new_snapshot))
      |> should
      |> match_equal(#(False, Ok("TOTAL 0.00\n")))
      |> require_match("the run should pass and write the value")
    }),
  ])
}

const new_snapshot = "build/guide_snapshots/new.snap"

fn suite_with_a_new_snapshot() {
  describe("Receipt", [
    it("renders a new receipt", fn() {
      // Act
      let actual_value = "TOTAL 0.00\n"

      // Assert
      actual_value
      |> should
      |> match_snapshot(new_snapshot)
      |> require_match("the receipt should match the snapshot")
    }),
  ])
}
