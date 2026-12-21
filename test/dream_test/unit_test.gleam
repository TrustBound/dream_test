import dream_test/matchers.{match_equal, require_match, should}
import dream_test/runner.{new, run}
import dream_test/types.{
  type AssertionResult, type Status, type TestResult, AfterAll, AfterEach,
  AssertionFailed, AssertionFailure, AssertionOk, BeforeAll, BeforeEach, Failed,
  NoInput, Passed, SetupFailed, Skipped, Test, Unit, get_full_name, get_tests,
}
import dream_test/unit.{
  after_all, after_each, before_all, before_each, describe, group, it, skip,
  with_tags,
}
import gleam/list.{map}
import gleam/option.{None}

pub fn tests() {
  describe("dream_test/unit", [
    it("builds a suite and executes tests", fn() {
      // Arrange
      let suite =
        describe("inner", [
          it("passes", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          })
          |> with_tags(["smoke"]),
        ])

      let results =
        new([suite])
        |> run()
        |> get_tests
      let assert [r] = results

      // Act
      let actual_value = #(
        r.name,
        get_full_name(r.groups, r.name),
        r.status,
        r.tags,
        r.failures,
        r.kind,
      )

      // Assert
      actual_value
      |> should
      |> match_equal(#(
        "passes",
        ["inner", "passes"],
        Passed,
        ["smoke"],
        [],
        Unit,
      ))
      |> require_match("runner should execute a unit suite deterministically")
    }),

    it("propagates tags from groups to tests", fn() {
      // Arrange
      let suite =
        describe("root", [
          group("g", [
            group("nested", [
              it("t", fn() {
                // Act
                let outcome = AssertionOk

                // Assert
                Ok(outcome)
              })
              |> with_tags(["leaf"]),
            ])
            |> with_tags(["inner"]),
          ])
          |> with_tags(["group"]),
        ])

      let results =
        new([suite])
        |> run()
        |> get_tests
      let assert [r] = results

      // Act
      let actual_value = r.tags

      // Assert
      actual_value
      |> should
      |> match_equal(["group", "inner", "leaf"])
      |> require_match("test tags should include group tags + test tags")
    }),

    it("returns Failed status when assertion fails", fn() {
      // Arrange
      let suite =
        describe("root", [
          it("fails", fn() {
            // Act
            let outcome =
              AssertionFailed(AssertionFailure(
                operator: "x",
                message: "y",
                payload: None,
              ))

            // Assert
            Ok(outcome)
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
      |> match_equal(Failed)
      |> require_match("failed assertion should produce Failed status")
    }),

    it("before_all failure gives SetupFailed and skips the test body", fn() {
      // Arrange
      let suite =
        describe("root", [
          before_all(fn() { Error("nope") }),
          it("should not run", fn() {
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
      let actual_value = #(r.status, r.failures)

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(SetupFailed, [
          AssertionFailure(
            operator: "before_all",
            message: "nope",
            payload: None,
          ),
        ]),
      )
      |> require_match(
        "before_all error should give SetupFailed without running the body",
      )
    }),

    it("skip reports the test as skipped without running it", fn() {
      // Arrange
      let suite =
        describe("root", [
          skip("skipped", fn() {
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

    it("before_all that succeeds lets the tests run", fn() {
      // Arrange
      let suite =
        describe("root", [
          before_all(fn() { Ok(Nil) }),
          it("runs", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])

      // Act
      let actual_value =
        new([suite])
        |> run()
        |> get_tests
        |> statuses

      // Assert
      actual_value
      |> should
      |> match_equal([Passed])
      |> require_match("the test should pass after a good before_all")
    }),

    it("before_each that succeeds lets the test run", fn() {
      // Arrange
      let suite =
        describe("root", [
          before_each(fn() { Ok(Nil) }),
          it("runs", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])

      // Act
      let actual_value =
        new([suite])
        |> run()
        |> get_tests
        |> statuses

      // Assert
      actual_value
      |> should
      |> match_equal([Passed])
      |> require_match("the test should pass after a good before_each")
    }),

    it("before_each failure fails the test with its message", fn() {
      // Arrange
      let suite =
        describe("root", [
          before_each(fn() { Error("nope") }),
          it("should not run", fn() {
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
      let actual_value = #(r.status, r.failures)

      // Assert
      actual_value
      |> should
      |> match_equal(
        #(SetupFailed, [
          AssertionFailure(
            operator: "before_each",
            message: "nope",
            payload: None,
          ),
        ]),
      )
      |> require_match("before_each error should fail the test")
    }),

    it("after_each and after_all run after a passing test", fn() {
      // Arrange
      let suite =
        describe("root", [
          after_each(fn() { Ok(Nil) }),
          after_all(fn() { Ok(Nil) }),
          it("runs", fn() {
            // Act
            let outcome = AssertionOk

            // Assert
            Ok(outcome)
          }),
        ])

      // Act
      let actual_value =
        new([suite])
        |> run()
        |> get_tests
        |> statuses

      // Assert
      actual_value
      |> should
      |> match_equal([Passed])
      |> require_match("good teardown hooks should keep the test passing")
    }),

    it("with_tags leaves a hook node as it is", fn() {
      // Arrange
      let hook = before_all(fn() { Ok(Nil) })

      // Act
      let actual_value = with_tags(hook, ["tag"])

      // Assert
      actual_value
      |> should
      |> match_equal(hook)
      |> require_match("with_tags should not change a hook node")
    }),

    it("before_all stores the setup function as the user wrote it", fn() {
      // Act
      let actual_value = before_all(setup_ok)

      // Assert
      actual_value
      |> should
      |> match_equal(BeforeAll(NoInput(setup_ok)))
      |> require_match("before_all should store setup_ok with no adapter")
    }),

    it("before_each stores the setup function as the user wrote it", fn() {
      // Act
      let actual_value = before_each(setup_ok)

      // Assert
      actual_value
      |> should
      |> match_equal(BeforeEach(NoInput(setup_ok)))
      |> require_match("before_each should store setup_ok with no adapter")
    }),

    it("after_each stores the teardown function as the user wrote it", fn() {
      // Act
      let actual_value = after_each(setup_ok)

      // Assert
      actual_value
      |> should
      |> match_equal(AfterEach(NoInput(setup_ok)))
      |> require_match("after_each should store setup_ok with no adapter")
    }),

    it("after_all stores the teardown function as the user wrote it", fn() {
      // Act
      let actual_value = after_all(setup_ok)

      // Assert
      actual_value
      |> should
      |> match_equal(AfterAll(NoInput(setup_ok)))
      |> require_match("after_all should store setup_ok with no adapter")
    }),

    it("it stores the test body as the user wrote it", fn() {
      // Act
      let actual_value = it("body", passing_body)

      // Assert
      actual_value
      |> should
      |> match_equal(Test(
        name: "body",
        tags: [],
        kind: Unit,
        run: NoInput(passing_body),
        timeout_ms: None,
        source: None,
      ))
      |> require_match("it should store passing_body with no adapter")
    }),
  ])
}

fn statuses(results: List(TestResult)) -> List(Status) {
  map(results, fn(result) { result.status })
}

fn setup_ok() -> Result(Nil, String) {
  Ok(Nil)
}

fn passing_body() -> Result(AssertionResult, String) {
  // Act
  let outcome = AssertionOk

  // Assert
  Ok(outcome)
}
