import dream_test/context.{value}
import dream_test/matchers.{succeed}
import dream_test/runner.{new, run}
import dream_test/types.{type RunReport}
import dream_test/unit_context.{after_each, describe, it}
import gleam/io.{println}

pub fn main() -> RunReport {
  new([
    describe("Session", value("session-1"), [
      after_each(close_session),
      it("is open", fn(_session: String) {
        // Act
        let outcome = succeed()

        // Assert
        Ok(outcome)
      }),
    ]),
  ])
  |> run()
}

fn close_session(session: String) -> Result(Nil, String) {
  println("closing " <> session)
  Ok(Nil)
}
