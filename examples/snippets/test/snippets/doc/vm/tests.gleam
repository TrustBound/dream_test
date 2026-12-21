import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import dream_test/vm.{arguments, directory, environment, new, set_timeout_ms}
import snippets/doc/vm/arguments.{greet_ada}
import snippets/doc/vm/directory.{in_the_fixtures_folder}
import snippets/doc/vm/environment.{with_a_database_url}
import snippets/doc/vm/format_error.{explain_a_private_main}
import snippets/doc/vm/new.{default_settings}
import snippets/doc/vm/timeout_ms.{with_one_minute}

pub fn tests() -> TestSuite {
  describe("Doc examples: vm", [
    it("default_settings returns the default settings", fn() {
      // Act
      let actual_value = default_settings()

      // Assert
      actual_value
      |> should
      |> match_equal(new())
      |> require_match("expected the default settings")
    }),
    it("greet_ada sets the arguments", fn() {
      // Act
      let actual_value = greet_ada()

      // Assert
      actual_value
      |> should
      |> match_equal(new() |> arguments(["greet", "Ada"]))
      |> require_match("expected the two arguments")
    }),
    it("with_a_database_url adds the variable", fn() {
      // Act
      let actual_value = with_a_database_url()

      // Assert
      actual_value
      |> should
      |> match_equal(
        new()
        |> environment([#("DATABASE_URL", "postgres://localhost:5432/app_test")]),
      )
      |> require_match("expected DATABASE_URL")
    }),
    it("in_the_fixtures_folder sets the directory", fn() {
      // Act
      let actual_value = in_the_fixtures_folder()

      // Assert
      actual_value
      |> should
      |> match_equal(new() |> directory("test/fixtures"))
      |> require_match("expected test/fixtures")
    }),
    it("with_one_minute sets the timeout", fn() {
      // Act
      let actual_value = with_one_minute()

      // Assert
      actual_value
      |> should
      |> match_equal(new() |> set_timeout_ms(60_000))
      |> require_match("expected 60_000 ms")
    }),
    it("explain_a_private_main says to make main public", fn() {
      // Act
      let actual_value = explain_a_private_main()

      // Assert
      actual_value
      |> should
      |> match_equal(
        "vm.run cannot call app@cli_test.run_cli because it is private. Make it a pub fn.",
      )
      |> require_match("expected the NotPublic message")
    }),
  ])
}
