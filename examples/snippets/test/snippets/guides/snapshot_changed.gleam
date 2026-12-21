//// A receipt test after a change to the receipt: it compares a new
//// receipt with the snapshot of the old one. The failing suite is
//// `changed_receipt_tests`, so test discovery runs only `tests`, which
//// checks that it fails.

import dream_test/matchers.{match_equal, match_snapshot, require_match, should}
import dream_test/reporters/summary.{count}
import dream_test/runner.{new, run, silent}
import dream_test/unit.{describe, it}
import snippets/guides/snapshot_receipt.{render_receipt}

pub fn changed_receipt_tests() {
  describe("Receipt", [
    it("renders the items and the total", fn() {
      // Act
      let actual_value = render_receipt([#("coffee", 350), #("croissant", 295)])

      // Assert
      actual_value
      |> should
      |> match_snapshot("./test/snapshots/guide_receipt.snap")
      |> require_match("the receipt should match the snapshot")
    }),
  ])
}

pub fn tests() {
  describe("A changed receipt", [
    it("fails its snapshot test", fn() {
      // Act
      let report =
        new([changed_receipt_tests()])
        |> silent()
        |> run()

      // Assert
      count(report).failed
      |> should
      |> match_equal(1)
      |> require_match("the changed receipt should not match")
    }),
  ])
}
