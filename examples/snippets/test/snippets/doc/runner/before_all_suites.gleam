import dream_test/matchers.{succeed}
import dream_test/runner.{before_all_suites, new, run}
import dream_test/types.{type RunReport, type SuiteInfo}
import dream_test/unit.{describe, it}
import gleam/int.{to_string}
import gleam/io.{println}
import gleam/list.{length}

pub fn main() -> RunReport {
  new([
    describe("Cart", [
      it("starts empty", fn() { Ok(succeed()) }),
    ]),
    describe("Orders", [
      it("lists no orders", fn() { Ok(succeed()) }),
    ]),
  ])
  |> before_all_suites(log_suite_count)
  |> run()
}

fn log_suite_count(suites: List(SuiteInfo)) -> Result(Nil, String) {
  println("running " <> to_string(length(suites)) <> " suites")
  Ok(Nil)
}
