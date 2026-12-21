import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{
  AssertionFailure, CustomMatcherFailure, MatchFailed, MatchOk,
}
import dream_test/unit.{describe, group, it}
import gleam/option.{None, Some}
import snippets/guides/custom_matchers_response.{
  Response, have_body, have_status,
}

pub fn tests() {
  describe("Response matchers", [
    group("have_status", [
      it("passes the response on when the status matches", fn() {
        // Arrange
        let response = Response(status: 200, body: "ok")

        // Act
        let result = have_status(MatchOk(response), 200)

        // Assert
        result
        |> should
        |> match_equal(MatchOk(response))
        |> require_match("a matching status should pass the response on")
      }),
      it("fails with the actual status when it differs", fn() {
        // Arrange
        let response = Response(status: 404, body: "Not found")

        // Act
        let result = have_status(MatchOk(response), 200)

        // Assert
        result
        |> should
        |> match_equal(
          MatchFailed(AssertionFailure(
            operator: "have_status",
            message: "",
            payload: Some(CustomMatcherFailure(
              actual: "404",
              description: "expected the status 200",
            )),
          )),
        )
        |> require_match("a different status should fail with both statuses")
      }),
      it("keeps a failure from an earlier matcher", fn() {
        // Arrange
        let earlier =
          AssertionFailure(operator: "be_ok", message: "", payload: None)

        // Act
        let result = have_status(MatchFailed(earlier), 200)

        // Assert
        result
        |> should
        |> match_equal(MatchFailed(earlier))
        |> require_match("an earlier failure should pass through unchanged")
      }),
    ]),
    group("have_body", [
      it("passes the body on", fn() {
        // Act
        let result = have_body(MatchOk(Response(status: 200, body: "Hi")))

        // Assert
        result
        |> should
        |> match_equal(MatchOk("Hi"))
        |> require_match("the next matcher should get the body")
      }),
    ]),
  ])
}
