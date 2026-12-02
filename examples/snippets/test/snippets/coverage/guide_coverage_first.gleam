import app/cart.{total}
import dream_test/coverage.{show_missing, source_directory}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/reporters/bdd
import dream_test/runner.{exit_on_failure, results_reporters, run}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("Cart", [
    it("totals an empty cart", fn() {
      total([])
      |> should
      |> be_equal(0)
      |> or_fail_with("an empty cart should cost nothing")
    }),
    it("totals two prices", fn() {
      total([250, 1000])
      |> should
      |> be_equal(1250)
      |> or_fail_with("the total should be the sum of the prices")
    }),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> results_reporters([bdd.new()])
  |> runner.coverage(
    coverage.new()
    |> source_directory("src/app")
    |> show_missing(),
  )
  |> exit_on_failure()
  |> run()
}
