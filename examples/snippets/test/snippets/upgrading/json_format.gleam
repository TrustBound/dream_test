import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/reporters/json.{format}
import dream_test/runner.{new, run}
import dream_test/unit.{describe, it}
import gleam/string.{contains}

pub fn main() {
  let report = new([example_suite()]) |> run()
  format(report)
}

pub fn tests() {
  describe("JSON format", [
    it("writes schema version 2.0", fn() {
      // Act
      let actual_value =
        main()
        |> contains("\"version\":\"2.0\"")

      // Assert
      actual_value
      |> should
      |> match_equal(True)
      |> require_match("expected the JSON schema version 2.0")
    }),
  ])
}

fn example_suite() {
  describe("Example Suite", [
    it("passes", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}
