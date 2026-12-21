//// Comprehensive test suite demonstrating all Dream Test features.
////
//// This example follows AAA (Arrange-Act-Assert) black-box testing:
//// - Arrange: Set up test data and preconditions
//// - Act: Execute the behavior being tested
//// - Assert: Verify the expected outcome
////
//// Tests interact only with the public API — no internal state inspection.

import cache_app.{clear, delete, get, get_or, has, keys, pop, set, start, update}
import dream_test/coverage
import dream_test/matchers.{
  contain, match_empty, match_equal, match_error, match_false,
  match_greater_than, match_length, match_none, match_ok, match_some, match_true,
  require_match, should,
}
import dream_test/reporters/bdd.{color}
import dream_test/reporters/progress
import dream_test/runner.{
  load_coverage_settings, run, set_exit_on_failure, set_progress_reporter,
  set_results_reporters,
}
import dream_test/unit.{
  after_all, after_each, before_all, before_each, describe, group, it,
}
import gleam/io.{println}
import gleam/option.{Some}
import gleam/result

// ============================================================================
// Test Suite
// ============================================================================

pub fn suites() {
  [
    describe("Cache", [
      // -------------------------------------------------------------------------
      // Basic Operations
      // -------------------------------------------------------------------------
      group("get and set", [
        it("retrieves a stored value", fn() {
          // Arrange
          let cache = start()
          set(cache, "name", "Alice")

          // Act
          let result = get(cache, "name")

          // Assert
          result
          |> should
          |> match_some()
          |> match_equal("Alice")
          |> require_match("get() should return the stored value")
        }),

        it("returns None for keys that were never set", fn() {
          // Arrange
          let cache = start()

          // Act
          let result = get(cache, "nonexistent")

          // Assert
          result
          |> should
          |> match_none()
          |> require_match("get() should return None for missing keys")
        }),

        it("overwrites previous values for the same key", fn() {
          // Arrange
          let cache = start()
          set(cache, "version", "1.0")

          // Act
          set(cache, "version", "2.0")
          let result = get(cache, "version")

          // Assert
          result
          |> should
          |> match_some()
          |> match_equal("2.0")
          |> require_match("set() should overwrite existing values")
        }),
      ]),

      group("delete", [
        it("removes an existing key", fn() {
          // Arrange
          let cache = start()
          set(cache, "temp", "data")

          // Act
          delete(cache, "temp")
          let result = get(cache, "temp")

          // Assert
          result
          |> should
          |> match_none()
          |> require_match("delete() should remove the key")
        }),

        it("does nothing when deleting a nonexistent key", fn() {
          // Arrange
          let cache = start()
          set(cache, "keep", "this")

          // Act
          delete(cache, "nonexistent")
          let kept = get(cache, "keep")
          let size = cache_app.size(cache)

          // Assert
          use _ <- result.try(
            kept
            |> should
            |> match_some()
            |> require_match("Other keys should be unaffected"),
          )

          size
          |> should
          |> match_equal(1)
          |> require_match("Size should remain unchanged")
        }),
      ]),

      group("clear", [
        it("removes all entries", fn() {
          // Arrange
          let cache = start()
          set(cache, "a", "1")
          set(cache, "b", "2")
          set(cache, "c", "3")

          // Act
          clear(cache)

          // Assert
          let size = cache_app.size(cache)
          size
          |> should
          |> match_equal(0)
          |> require_match("clear() should remove all entries")
        }),

        it("leaves cache usable after clearing", fn() {
          // Arrange
          let cache = start()
          set(cache, "old", "data")
          clear(cache)

          // Act
          set(cache, "new", "data")
          let result = get(cache, "new")

          // Assert
          result
          |> should
          |> match_some()
          |> match_equal("data")
          |> require_match("Cache should work normally after clear()")
        }),
      ]),

      // -------------------------------------------------------------------------
      // Collection Operations
      // -------------------------------------------------------------------------
      group("keys", [
        it("returns empty list for new cache", fn() {
          // Arrange
          let cache = start()

          // Act
          let result = keys(cache)

          // Assert
          result
          |> should
          |> match_empty()
          |> require_match("New cache should have no keys")
        }),

        it("returns all stored keys", fn() {
          // Arrange
          let cache = start()
          set(cache, "first", "1")
          set(cache, "second", "2")
          set(cache, "third", "3")

          // Act
          let result = keys(cache)

          // Assert
          use _ <- result.try(
            result
            |> should
            |> match_length(3)
            |> require_match("Should return all 3 keys"),
          )

          result
          |> should
          |> contain("second")
          |> require_match("Keys should include 'second'")
        }),
      ]),

      group("size", [
        it("returns zero for empty cache", fn() {
          // Arrange
          let cache = start()

          // Act
          let result = cache_app.size(cache)

          // Assert
          result
          |> should
          |> match_equal(0)
          |> require_match("Empty cache should have size 0")
        }),

        it("increases as items are added", fn() {
          // Arrange
          let cache = start()

          // Act
          set(cache, "one", "1")
          let after_one = cache_app.size(cache)
          set(cache, "two", "2")
          let after_two = cache_app.size(cache)

          // Assert
          use _ <- result.try(
            after_one
            |> should
            |> match_equal(1)
            |> require_match("Size should be 1 after first insert"),
          )

          after_two
          |> should
          |> match_equal(2)
          |> require_match("Size should be 2 after second insert")
        }),

        it("does not increase when overwriting", fn() {
          // Arrange
          let cache = start()
          set(cache, "key", "first")

          // Act
          set(cache, "key", "second")
          let result = cache_app.size(cache)

          // Assert
          result
          |> should
          |> match_equal(1)
          |> require_match("Overwriting should not increase size")
        }),
      ]),

      // -------------------------------------------------------------------------
      // Convenience Functions
      // -------------------------------------------------------------------------
      group("get_or", [
        it("returns stored value when key exists", fn() {
          // Arrange
          let cache = start()
          set(cache, "exists", "actual")

          // Act
          let result = get_or(cache, "exists", "default")

          // Assert
          result
          |> should
          |> match_equal("actual")
          |> require_match("Should return actual value, not default")
        }),

        it("returns default when key is missing", fn() {
          // Arrange
          let cache = start()

          // Act
          let result = get_or(cache, "missing", "fallback")

          // Assert
          result
          |> should
          |> match_equal("fallback")
          |> require_match("Should return default for missing key")
        }),
      ]),

      group("has", [
        it("returns true when key exists", fn() {
          // Arrange
          let cache = start()
          set(cache, "present", "here")

          // Act
          let result = has(cache, "present")

          // Assert
          result
          |> should
          |> match_true()
          |> require_match("has() should return True for existing key")
        }),

        it("returns false when key is missing", fn() {
          // Arrange
          let cache = start()

          // Act
          let result = has(cache, "absent")

          // Assert
          result
          |> should
          |> match_false()
          |> require_match("has() should return False for missing key")
        }),
      ]),

      group("update", [
        it("transforms existing value and returns Ok", fn() {
          // Arrange
          let cache = start()
          set(cache, "counter", 10)

          // Act
          let result = update(cache, "counter", fn(n) { n * 2 })

          // Assert
          result
          |> should
          |> match_ok()
          |> match_equal(20)
          |> require_match("update() should return Ok with new value")
        }),

        it("persists the transformed value", fn() {
          // Arrange
          let cache = start()
          set(cache, "counter", 5)

          // Act
          let _ = update(cache, "counter", fn(n) { n + 3 })
          let result = get(cache, "counter")

          // Assert
          result
          |> should
          |> match_some()
          |> match_equal(8)
          |> require_match("Updated value should be persisted")
        }),

        it("returns Error for missing key", fn() {
          // Arrange
          let cache = start()

          // Act
          let result = update(cache, "missing", fn(n) { n + 1 })

          // Assert
          result
          |> should
          |> match_error()
          |> require_match("update() should return Error for missing key")
        }),
      ]),

      group("pop", [
        it("returns and removes the value", fn() {
          // Arrange
          let cache = start()
          set(cache, "temp", "data")

          // Act
          let popped = pop(cache, "temp")
          let after = get(cache, "temp")

          // Assert
          use _ <- result.try(
            popped
            |> should
            |> match_some()
            |> match_equal("data")
            |> require_match("pop() should return the value"),
          )

          after
          |> should
          |> match_none()
          |> require_match("Key should be removed after pop()")
        }),

        it("returns None for missing key", fn() {
          // Arrange
          let cache = start()

          // Act
          let result = pop(cache, "nonexistent")

          // Assert
          result
          |> should
          |> match_none()
          |> require_match("pop() should return None for missing key")
        }),
      ]),

      // -------------------------------------------------------------------------
      // Nested Describe Blocks
      // -------------------------------------------------------------------------
      group("nested organization", [
        group("outer group", [
          it("test at outer level", fn() {
            // Act
            let value = Some("outer")

            // Assert
            value
            |> should
            |> match_some()
            |> match_equal("outer")
            |> require_match("Should be Some(\"outer\")")
          }),

          group("inner group", [
            it("test at inner level", fn() {
              // Arrange
              let list = [1, 2, 3]

              // Act
              use _ <- result.try(
                list
                |> should
                |> match_length(3)
                |> require_match("List should have 3 elements"),
              )

              // Assert
              list
              |> should
              |> contain(2)
              |> require_match("List should contain 2")
            }),
          ]),
        ]),
      ]),
    ]),
    describe("Lifecycle hooks demo", [
      before_all(fn() {
        // Arrange (once for entire suite)
        Ok(Nil)
      }),

      before_each(fn() {
        // Arrange (before each test)
        Ok(Nil)
      }),

      it("first test runs after hooks", fn() {
        // Act
        let actual_value = True

        // Assert
        actual_value
        |> should
        |> match_true()
        |> require_match("Test should pass")
      }),

      it("second test also gets fresh setup", fn() {
        // Act
        let actual_value = 42

        // Assert
        actual_value
        |> should
        |> match_greater_than(0)
        |> require_match("42 should be positive")
      }),

      after_each(fn() {
        // Cleanup (after each test)
        Ok(Nil)
      }),

      after_all(fn() {
        // Cleanup (once for entire suite)
        Ok(Nil)
      }),
    ]),
  ]
}

// ============================================================================
// Main Entry Point
// ============================================================================

pub fn main() {
  println("")
  println("Cache App — Dream Test Example")
  println("===============================")
  println("")

  runner.new(suites())
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new() |> color()])
  |> load_coverage_settings(coverage.new())
  |> set_exit_on_failure()
  |> run()
}
