// ❌ Bad: Redundant alias
import dream_test/matchers.{be_equal, or_fail_with} as should
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("STANDARDS.md rule 7, Bad: a redundant alias", [
    it("works, but every matcher needs the prefix", fn() {
      1 + 1
      |> should.should
      |> be_equal(2)
      |> or_fail_with("1 + 1 should be 2")
    }),
  ])
}
