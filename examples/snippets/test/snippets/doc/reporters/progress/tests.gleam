import dream_test/matchers.{match_equal, require_match, should}
import dream_test/suite.{type TestSuite}
import dream_test/types.{AssertionOk}
import dream_test/unit.{describe, it}
import gleam/result
import snippets/doc/reporters/progress/line.{started_line_shows_an_empty_bar}
import snippets/doc/reporters/progress/progress_event.{
  finished_line_ends_the_bar,
}
import snippets/doc/reporters/progress/render.{started_render_is_an_empty_bar}
import snippets_child_vm.{
  ChildRun, it_runs_in_child_vm, progress_done_line, run,
  without_progress_and_durations_in,
}

pub fn tests() -> TestSuite {
  describe("Doc examples: reporters/progress", [
    it_runs_in_child_vm("new main ends with a full bar for three tests", fn() {
      // Act
      let result =
        run("snippets/doc/reporters/progress/new", "main")
        |> result.map(without_progress_and_durations_in)

      // Assert
      result
      |> should
      |> match_equal(
        Ok(ChildRun(
          status: 0,
          output: progress_done_line(3) <> "",
          error_output: "",
        )),
      )
      |> require_match("expected the progress line to end with a full bar")
    }),
    it_runs_in_child_vm("progress_reporter main ends with a full bar", fn() {
      // Act
      let result =
        run("snippets/reporters/progress_reporter", "main")
        |> result.map(without_progress_and_durations_in)

      // Assert
      result
      |> should
      |> match_equal(
        Ok(ChildRun(
          status: 0,
          output: progress_done_line(2) <> "",
          error_output: "",
        )),
      )
      |> require_match("expected the progress line to end with a full bar")
    }),
    it("finished_line_ends_the_bar passes", fn() {
      // Act
      let result = finished_line_ends_the_bar()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected finished_line_ends_the_bar to pass")
    }),
    it("started_line_shows_an_empty_bar passes", fn() {
      // Act
      let result = started_line_shows_an_empty_bar()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected started_line_shows_an_empty_bar to pass")
    }),
    it("started_render_is_an_empty_bar passes", fn() {
      // Act
      let result = started_render_is_an_empty_bar()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected started_render_is_an_empty_bar to pass")
    }),
  ])
}
