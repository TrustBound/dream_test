import dream_test/matchers.{succeed}
import dream_test/runner.{add_after_each_test, new, run}
import dream_test/types.{type RunReport, type TestInfo}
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
  |> add_after_each_test(log_finished_test)
  |> run()
}

fn log_finished_test(info: TestInfo) -> Result(Nil, String) {
  println("finished " <> info.name)
  Ok(Nil)
}
