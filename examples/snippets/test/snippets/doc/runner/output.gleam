import dream_test/matchers.{succeed}
import dream_test/runner.{Output, new, output, run}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}
import gleam/io.{print, print_error}

pub fn tests() -> TestSuite {
  describe("Example", [
    it("works", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn main() -> RunReport {
  new([tests()])
  |> output(Output(out: print, error: print_error))
  |> run()
}
