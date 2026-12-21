import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import gleam/io.{println}
import gleam/string.{replace}

pub fn tests() {
  describe("Coverage markers", [
    it("converts the old record format", fn() {
      // Act
      let actual_value = convert_legacy("a;b")

      // Assert
      actual_value
      |> should
      |> match_equal("a,b")
      |> require_match("semicolons should become commas")
    }),
  ])
}

pub fn log(message: String) -> Nil {
  // coverage:ignore
  println(message)
}

// coverage:ignore-start debug helpers
pub fn dump(value: a) -> a {
  echo value
}

// coverage:ignore-end

// coverage:ignore-function only old callers use this
/// Converts the old record format.
pub fn convert_legacy(record: String) -> String {
  replace(record, ";", ",")
}
