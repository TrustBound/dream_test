import dream_test/matchers.{succeed}
import dream_test/runner.{add_after_each_suite, new, run}
import dream_test/types.{type RunReport, type SuiteInfo}
import dream_test/unit.{describe, it}
import gleam/io.{println}

pub fn main() -> RunReport {
  new([
    describe("Cart", [
      it("starts empty", fn() {
        // Act
        let outcome = succeed()

        // Assert
        Ok(outcome)
      }),
    ]),
  ])
  |> add_after_each_suite(log_suite_end)
  |> run()
}

fn log_suite_end(info: SuiteInfo) -> Result(Nil, String) {
  println("finished suite " <> info.name)
  Ok(Nil)
}
