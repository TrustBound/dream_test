//// Tests of `vm.format_error`: one message for each error.

import dream_test/matchers.{match_equal, require_match, should}
import dream_test/unit.{describe, it}
import dream_test/vm.{
  InputNotPortable, NoReport, NotANamedFunction, NotPublic, TimedOut,
  UnsupportedPlatform, format_error,
}

pub fn tests() {
  describe("vm.format_error", [
    it("explains NotANamedFunction", fn() {
      // Act
      let actual_value = format_error(NotANamedFunction("-tests/0-fun-0-"))

      // Assert
      actual_value
      |> should
      |> match_equal(
        "vm.run needs a public, named function as main, not the anonymous function -tests/0-fun-0-. Move the body into a pub fn and pass that function.",
      )
      |> require_match("expected the NotANamedFunction message")
    }),
    it("explains NotPublic", fn() {
      // Act
      let actual_value = format_error(NotPublic("app@cli_test", "run_cli"))

      // Assert
      actual_value
      |> should
      |> match_equal(
        "vm.run cannot call app@cli_test.run_cli because it is private. Make it a pub fn.",
      )
      |> require_match("expected the NotPublic message")
    }),
    it("explains InputNotPortable", fn() {
      // Act
      let actual_value = format_error(InputNotPortable("<0.90.0>"))

      // Assert
      actual_value
      |> should
      |> match_equal(
        "vm.run cannot send the input to the new BEAM, because it holds <0.90.0>. Send data, and create processes and connections in main.",
      )
      |> require_match("expected the InputNotPortable message")
    }),
    it("explains TimedOut with the output", fn() {
      // Act
      let actual_value = format_error(TimedOut(500, "out\n", "err\n"))

      // Assert
      actual_value
      |> should
      |> match_equal(
        "The new BEAM did not end within 500 ms. Set a longer vm.timeout_ms, or check main for a wait that does not end.\nstdout:\nout\n\nstderr:\nerr\n",
      )
      |> require_match("expected the TimedOut message")
    }),
    it("explains NoReport with the output", fn() {
      // Act
      let actual_value = format_error(NoReport(1, "", "err\n"))

      // Assert
      actual_value
      |> should
      |> match_equal(
        "The new BEAM ended with exit code 1 and did not write its line counts. Halt with a direct call to erlang:halt in a measured module.\nstdout:\n\nstderr:\nerr\n",
      )
      |> require_match("expected the NoReport message")
    }),
    it("explains UnsupportedPlatform", fn() {
      // Act
      let actual_value = format_error(UnsupportedPlatform("{win32,nt}"))

      // Assert
      actual_value
      |> should
      |> match_equal("vm.run needs macOS or Linux. This OS is {win32,nt}.")
      |> require_match("expected the UnsupportedPlatform message")
    }),
  ])
}
