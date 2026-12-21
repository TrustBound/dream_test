import dream_test/matchers.{match_substring, require_match, should}
import dream_test/unit.{describe, it}
import snippets/guides/custom_matchers_response.{handle, have_body, have_status}

pub fn tests() {
  describe("handle", [
    it("greets a user by name", fn() {
      // Act
      let actual_value = handle("/hello/alice")

      // Assert
      actual_value
      |> should
      |> have_status(200)
      |> have_body()
      |> match_substring("alice")
      |> require_match("the greeting should name alice")
    }),
  ])
}

/// A test that fails at the custom matcher, for the report in the guide.
/// It is not in `tests`, so test discovery does not run it.
pub fn failing_tests() {
  describe("handle", [
    it("greets a user who is not there", fn() {
      // Act
      let actual_value = handle("/hello")

      // Assert
      actual_value
      |> should
      |> have_status(200)
      |> have_body()
      |> match_substring("alice")
      |> require_match("the greeting should name alice")
    }),
  ])
}
