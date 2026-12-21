import dream_test/matchers.{succeed}
import dream_test/runner.{add_after_all_suites, new, run}
import dream_test/types.{type RunReport, type SuiteInfo}
import dream_test/unit.{describe, it}
import gleam/int.{to_string}
import gleam/io.{println}
import gleam/list.{length}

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
    describe("Orders", [
      it("lists no orders", fn() {
        // Act
        let outcome = succeed()

        // Assert
        Ok(outcome)
      }),
    ]),
  ])
  |> add_after_all_suites(log_suites_run)
  |> run()
}

fn log_suites_run(suites: List(SuiteInfo)) -> Result(Nil, String) {
  println("ran " <> to_string(length(suites)) <> " suites")
  Ok(Nil)
}
