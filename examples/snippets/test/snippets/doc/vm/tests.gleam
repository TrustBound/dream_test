import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import dream_test/vm.{arguments, directory, environment, new, timeout_ms}
import snippets/doc/vm/arguments.{greet_ada}
import snippets/doc/vm/directory.{in_the_fixtures_folder}
import snippets/doc/vm/environment.{with_a_database_url}
import snippets/doc/vm/format_error.{explain_a_private_main}
import snippets/doc/vm/new.{default_settings}
import snippets/doc/vm/timeout_ms.{with_one_minute}

pub fn tests() -> TestSuite {
  describe("Doc examples: vm", [
    it("default_settings returns the default settings", fn() {
      default_settings()
      |> should
      |> be_equal(new())
      |> or_fail_with("expected the default settings")
    }),
    it("greet_ada sets the arguments", fn() {
      greet_ada()
      |> should
      |> be_equal(new() |> arguments(["greet", "Ada"]))
      |> or_fail_with("expected the two arguments")
    }),
    it("with_a_database_url adds the variable", fn() {
      with_a_database_url()
      |> should
      |> be_equal(
        new()
        |> environment([#("DATABASE_URL", "postgres://localhost:5432/app_test")]),
      )
      |> or_fail_with("expected DATABASE_URL")
    }),
    it("in_the_fixtures_folder sets the directory", fn() {
      in_the_fixtures_folder()
      |> should
      |> be_equal(new() |> directory("test/fixtures"))
      |> or_fail_with("expected test/fixtures")
    }),
    it("with_one_minute sets the timeout", fn() {
      with_one_minute()
      |> should
      |> be_equal(new() |> timeout_ms(60_000))
      |> or_fail_with("expected 60_000 ms")
    }),
    it("explain_a_private_main says to make main public", fn() {
      explain_a_private_main()
      |> should
      |> be_equal(
        "vm.run cannot call app@cli_test.run_cli because it is private. Make it a pub fn.",
      )
      |> or_fail_with("expected the NotPublic message")
    }),
  ])
}
