import dream_test/context.{value}
import dream_test/file.{error_to_string, read, write}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{new, run}
import dream_test/types.{AssertionOk, get_tests}
import dream_test/unit.{describe, it}
import dream_test/unit_context.{
  after_each, before_all, before_each, describe as ctx_describe, group,
  it as ctx_it,
}

pub fn tests() {
  describe("hook ordering", [
    it("runs before_each outer→inner and after_each inner→outer", fn() {
      // Arrange
      let log_path = "test/fixtures/file/temp/hook_order/order.txt"

      let suite =
        ctx_describe("root", value(Nil), [
          before_all(fn(_context: Nil) { write_string(log_path, "") }),

          // Outer hooks
          before_each(fn(_context: Nil) {
            append_line(log_path, "outer_before\n")
          }),
          after_each(fn(_context: Nil) {
            append_line(log_path, "outer_after\n")
          }),

          group("inner", [
            // Inner hooks (declared in between; position shouldn't matter)
            after_each(fn(_context: Nil) {
              append_line(log_path, "inner_after\n")
            }),
            before_each(fn(_context: Nil) {
              append_line(log_path, "inner_before\n")
            }),

            ctx_it("passes", fn(_context: Nil) {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            }),
          ]),
        ])

      let results =
        new([suite])
        |> run()
        |> get_tests
      let assert [_r] = results

      // Act
      let actual_value = read(log_path)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(
        "outer_before\ninner_before\ninner_after\nouter_after\n",
      ))
      |> require_match("hook order should be deterministic")
    }),
  ])
}

fn append_line(path: String, line: String) -> Result(Nil, String) {
  case read(path) {
    Ok(existing) -> write_string(path, existing <> line)
    Error(e) -> Error(error_to_string(e))
  }
}

fn write_string(path: String, content: String) -> Result(Nil, String) {
  case write(path, content) {
    Ok(_) -> Ok(Nil)
    Error(e) -> Error(error_to_string(e))
  }
}
