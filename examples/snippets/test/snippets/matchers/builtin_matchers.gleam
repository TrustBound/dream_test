import dream_test/matchers.{
  contain, match_between, match_equal, match_false, match_length, match_ok,
  match_regex, match_some, match_substring, match_true, require_match, should,
}
import dream_test/unit.{describe, it}
import gleam/option.{Some}

pub fn tests() {
  describe("Built-in matchers", [
    it("boolean: be_true", fn() {
      // Act
      let actual_value = True

      // Assert
      actual_value
      |> should
      |> match_true()
      |> require_match("expected True")
    }),
    it("boolean: be_false", fn() {
      // Act
      let actual_value = False

      // Assert
      actual_value
      |> should
      |> match_false()
      |> require_match("expected False")
    }),
    it("option: be_some + equal", fn() {
      // Act
      let actual_value = Some(42)

      // Assert
      actual_value
      |> should
      |> match_some()
      |> match_equal(42)
      |> require_match("expected Some(42)")
    }),
    it("result: be_ok + equal", fn() {
      // Act
      let actual_value = Ok("hello")

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> match_equal("hello")
      |> require_match("expected Ok(\"hello\")")
    }),
    it("collection: have_length", fn() {
      // Act
      let actual_value = [1, 2, 3]

      // Assert
      actual_value
      |> should
      |> match_length(3)
      |> require_match("expected list length 3")
    }),
    it("collection: contain", fn() {
      // Act
      let actual_value = [1, 2, 3]

      // Assert
      actual_value
      |> should
      |> contain(2)
      |> require_match("expected list to contain 2")
    }),
    it("comparison: be_between", fn() {
      // Act
      let actual_value = 5

      // Assert
      actual_value
      |> should
      |> match_between(1, 10)
      |> require_match("expected 5 to be between 1 and 10")
    }),
    it("string: contain_string", fn() {
      // Act
      let actual_value = "hello world"

      // Assert
      actual_value
      |> should
      |> match_substring("world")
      |> require_match("expected substring match")
    }),
    it("string: match_regex", fn() {
      // Act
      let actual_value = "user-123"

      // Assert
      actual_value
      |> should
      |> match_regex("^user-\\d+$")
      |> require_match("expected an id like user-123")
    }),
  ])
}
