import dream_test/file.{error_to_string, read, write}
import dream_test/matchers.{match_regex, or_fail_with, should}
import dream_test/reporters/progress.{RunStartedProgress, line, new}
import dream_test/unit.{describe, it}
import gleam/result.{map_error, try, unwrap}

fn write_progress_line_to_file(text: String) {
  write("test/tmp/progress_line.txt", text)
  |> unwrap(Nil)
}

pub fn tests() {
  describe("Progress reporter: line", [
    it("writes an in-place line (including carriage return)", fn() {
      let reporter = new()
      line(reporter, RunStartedProgress(total: 10))
      |> write_progress_line_to_file

      use text <- try(
        read("test/tmp/progress_line.txt")
        |> map_error(error_to_string),
      )

      text
      |> should
      |> match_regex("\\r0/10 \\[[^\\]]+\\] 0%")
      |> or_fail_with(
        "expected progress output to include carriage-returned 0/10 0% line",
      )
    }),
  ])
}
