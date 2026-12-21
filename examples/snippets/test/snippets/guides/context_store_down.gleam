import dream_test/context.{setup}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/summary.{count}
import dream_test/runner.{new, run, silent}
import dream_test/unit.{describe}
import dream_test/unit_context.{it}

/// The user store suite with a setup that cannot start the store.
pub fn store_down_tests() {
  unit_context.describe(
    "User store",
    setup(
      fn() { Error("the store did not start: port 7000 is in use") },
      teardown: fn(_store: Nil) { Ok(Nil) },
    ),
    [
      it("finds a user by id", fn(_store: Nil) {
        // Act
        let actual_value = 1

        // Assert
        actual_value
        |> should
        |> match_equal(1)
        |> require_match("never runs")
      }),
    ],
  )
}

pub fn tests() {
  describe("A context setup that fails", [
    unit.it("gives SetupFailed", fn() {
      // Act
      let report =
        new([store_down_tests()])
        |> silent()
        |> run()

      // Assert
      count(report).setup_failed
      |> should
      |> match_equal(1)
      |> require_match("the test should be SetupFailed")
    }),
  ])
}
