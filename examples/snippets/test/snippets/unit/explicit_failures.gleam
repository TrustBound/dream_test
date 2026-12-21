import dream_test/matchers.{build_failure, succeed}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_exit_on_failure, set_progress_reporter, set_results_reporters,
}
import dream_test/unit.{describe, it}
import snippets.{divide}

pub fn tests() {
  describe("Explicit failures", [
    it("succeeds explicitly when division works", fn() {
      // Act
      let result = divide(10, 2)

      // Assert
      Ok(assert_success(result))
    }),
    it("fails explicitly when expecting an error", fn() {
      // Act
      let result = divide(10, 0)

      // Assert
      Ok(assert_failure(result))
    }),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}

fn assert_success(result) {
  case result {
    Ok(_) -> succeed()
    Error(_) -> build_failure("Should have succeeded")
  }
}

fn assert_failure(result) {
  case result {
    Ok(_) -> build_failure("Should have returned an error")
    Error(_) -> succeed()
  }
}
