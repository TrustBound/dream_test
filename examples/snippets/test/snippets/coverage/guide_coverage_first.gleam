import app/cart.{total}
import dream_test/coverage.{set_show_missing, set_source_directory}
import dream_test/matchers.{match_equal, require_match, should}
import dream_test/reporters/bdd
import dream_test/runner.{run, set_exit_on_failure, set_results_reporters}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("Cart", [
    it("totals an empty cart", fn() {
      // Act
      let actual_value = total([])

      // Assert
      actual_value
      |> should
      |> match_equal(0)
      |> require_match("an empty cart should cost nothing")
    }),
    it("totals two prices", fn() {
      // Act
      let actual_value = total([250, 1000])

      // Assert
      actual_value
      |> should
      |> match_equal(1250)
      |> require_match("the total should be the sum of the prices")
    }),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> set_results_reporters([bdd.new()])
  |> runner.coverage(
    coverage.new()
    |> set_source_directory("src/app")
    |> set_show_missing(),
  )
  |> set_exit_on_failure()
  |> run()
}
