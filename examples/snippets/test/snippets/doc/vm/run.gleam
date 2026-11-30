import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import dream_test/vm.{format_error, new, run}
import gleam/io.{println}
import gleam/result.{map_error, try}

/// Runs in the new BEAM. `run` calls it by its name, so it is a public,
/// named function.
pub fn greet(name: String) -> Nil {
  println("Hello, " <> name <> "!")
}

pub fn tests() -> TestSuite {
  describe("greet", [
    it("prints a greeting in a new BEAM", fn() {
      use outcome <- try(
        new()
        |> run(main: greet, input: "Ada")
        |> map_error(format_error),
      )
      outcome.stdout
      |> should
      |> be_equal("Hello, Ada!\n")
      |> or_fail_with("expected the greeting on stdout")
    }),
  ])
}
