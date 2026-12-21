import dream_test/context.{value}
import dream_test/matchers.{succeed}
import dream_test/runner.{new, run}
import dream_test/types.{type RunReport}
import dream_test/unit_context.{after_all, describe, it}
import gleam/io.{println}

pub fn main() -> RunReport {
  new([
    describe("Pool", value("pool-1"), [
      after_all(stop_pool),
      it("lends a connection", fn(_pool: String) {
        // Act
        let outcome = succeed()

        // Assert
        Ok(outcome)
      }),
      it("takes it back", fn(_pool: String) {
        // Act
        let outcome = succeed()

        // Assert
        Ok(outcome)
      }),
    ]),
  ])
  |> run()
}

fn stop_pool(pool: String) -> Result(Nil, String) {
  println("stopping " <> pool)
  Ok(Nil)
}
