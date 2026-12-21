//// Failure Showcase — Dream Test Reporting Demo
////
//// This runner intentionally executes only failing tests so you can quickly
//// inspect how Dream Test renders different failure modes.

import dream_test/reporters/bdd.{color}
import dream_test/reporters/progress
import dream_test/runner.{
  run, set_default_timeout_ms, set_progress_reporter, set_results_reporters,
}
import gherkin_failures
import gleam/io.{println}
import unit_failures

pub fn main() {
  println("")
  println("Failure Showcase — Dream Test Reporting Demo")
  println("===========================================")
  println("")

  runner.new([unit_failures.tests(), gherkin_failures.tests()])
  |> set_progress_reporter(progress.new())
  |> set_results_reporters([bdd.new() |> color()])
  |> set_default_timeout_ms(10)
  |> run()
}
