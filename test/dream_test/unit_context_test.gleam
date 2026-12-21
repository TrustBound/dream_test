import dream_test/context.{value}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{new, run}
import dream_test/types.{AssertionOk, Passed, Skipped, get_tests}
import dream_test/unit_context.{before_all, describe, group, it, skip, with_tags}

pub fn tests() {
  describe("dream_test/unit_context", value(Nil), [
    it("runs a context-aware test body", fn(_context: Nil) {
      // Act
      let outcome = AssertionOk

      // Assert
      Ok(outcome)
    }),

    it("propagates tags to tests", fn(_context: Nil) {
      // Arrange
      let suite =
        describe("root", value(Nil), [
          group("g", [
            it("t", fn(_ctx2: Nil) {
              // Act
              let outcome = AssertionOk

              // Assert
              Ok(outcome)
            })
            |> with_tags(["leaf"]),
          ])
          |> with_tags(["group"]),
        ])

      let results =
        new([suite])
        |> run()
        |> get_tests
      let assert [r] = results

      // Act
      let actual_value = #(r.status, r.tags)

      // Assert
      actual_value
      |> should
      |> match_equal(#(Passed, ["group", "leaf"]))
      |> require_match("status and tag propagation should match")
    }),

    it("allows before_all to transform context", fn(_context: Nil) {
      // Arrange
      let suite =
        describe("root", value(0), [
          before_all(fn(n: Int) { Ok(n + 1) }),
          it("sees updated context", fn(n: Int) {
            // Act
            let actual_value = n

            // Assert
            actual_value
            |> should
            |> match_equal(1)
            |> require_match("context should be 1")
          }),
        ])

      let results =
        new([suite])
        |> run()
        |> get_tests
      let assert [r] = results
      // Act
      let observed_value = r.status
      // Assert
      observed_value
      |> should
      |> match_equal(Passed)
      |> require_match("test should pass")
    }),

    it("skip reports the test as skipped without running it", fn(_context: Nil) {
      // Arrange
      let suite =
        describe("root", value(0), [
          skip("skipped", fn(_n: Int) {
            // Act
            let reason = "should not run"

            // Assert
            panic as reason
          }),
        ])

      let results =
        new([suite])
        |> run()
        |> get_tests
      let assert [r] = results

      // Act
      let actual_value = #(r.name, r.status, r.failures)

      // Assert
      actual_value
      |> should
      |> match_equal(#("skipped", Skipped, []))
      |> require_match("skip should give a Skipped result")
    }),

    it("with_tags leaves a hook node as it is", fn(_context: Nil) {
      // Arrange
      let hook = before_all(fn(n: Int) { Ok(n) })

      // Act
      let actual_value = with_tags(hook, ["tag"])

      // Assert
      actual_value
      |> should
      |> match_equal(hook)
      |> require_match("with_tags should not change a hook node")
    }),
  ])
}
