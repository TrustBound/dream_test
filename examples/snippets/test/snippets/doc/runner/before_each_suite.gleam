import dream_test/matchers.{succeed}
import dream_test/runner.{before_each_suite, new, run}
import dream_test/types.{type RunReport, type SuiteInfo}
import dream_test/unit.{describe, it}
import gleam/io.{println}

pub fn main() -> RunReport {
  new([
    describe("Cart", [
      it("starts empty", fn() { Ok(succeed()) }),
    ]),
  ])
  |> before_each_suite(log_suite_start)
  |> run()
}

fn log_suite_start(info: SuiteInfo) -> Result(Nil, String) {
  println("starting suite " <> info.name)
  Ok(Nil)
}
