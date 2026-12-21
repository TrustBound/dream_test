import dream_test/matchers.{succeed}
import dream_test/reporters/bdd
import dream_test/runner.{run, set_exit_on_failure, set_results_reporters}
import dream_test/unit.{
  after_all, after_each, before_all, before_each, describe, group, it,
}
import gleam/io.{println}

pub fn tests() {
  describe("Outer", [
    before_all(fn() {
      println("outer before_all")
      Ok(Nil)
    }),
    before_each(fn() {
      println("  outer before_each")
      Ok(Nil)
    }),
    after_each(fn() {
      println("  outer after_each")
      Ok(Nil)
    }),
    after_all(fn() {
      println("outer after_all")
      Ok(Nil)
    }),
    group("Inner", [
      before_each(fn() {
        println("    inner before_each")
        Ok(Nil)
      }),
      after_each(fn() {
        println("    inner after_each")
        Ok(Nil)
      }),
      it("runs in the middle", fn() {
        // Act
        println("      the test body")

        // Assert
        Ok(succeed())
      }),
    ]),
  ])
}

pub fn main() {
  runner.new([tests()])
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}
