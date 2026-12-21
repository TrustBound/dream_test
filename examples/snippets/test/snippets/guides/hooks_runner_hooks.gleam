import dream_test/matchers.{succeed}
import dream_test/reporters/bdd
import dream_test/runner.{
  add_after_all_suites, add_before_all_suites, add_before_each_suite,
  add_before_each_test, run, set_exit_on_failure, set_max_concurrency,
  set_results_reporters,
}
import dream_test/types.{type SuiteInfo, type TestInfo, get_full_name}
import dream_test/unit.{describe, it}
import gleam/int.{to_string}
import gleam/io.{println}
import gleam/list.{length}
import gleam/string.{join}

pub fn cart_tests() {
  describe("Cart", [
    it("starts empty", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
    it("adds an item", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn checkout_tests() {
  describe("Checkout", [
    it("charges the card", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn main() {
  runner.new([cart_tests(), checkout_tests()])
  |> set_max_concurrency(1)
  |> add_before_all_suites(start_database)
  |> add_after_all_suites(stop_database)
  |> add_before_each_suite(create_schema)
  |> add_before_each_test(log_test)
  |> set_results_reporters([bdd.new()])
  |> set_exit_on_failure()
  |> run()
}

fn start_database(suites: List(SuiteInfo)) -> Result(Nil, String) {
  println("start the database for " <> to_string(length(suites)) <> " suites")
  Ok(Nil)
}

fn stop_database(_suites: List(SuiteInfo)) -> Result(Nil, String) {
  println("stop the database")
  Ok(Nil)
}

fn create_schema(suite: SuiteInfo) -> Result(Nil, String) {
  println("  create a schema for " <> suite.name)
  Ok(Nil)
}

fn log_test(info: TestInfo) -> Result(Nil, String) {
  println("    run " <> join(get_full_name(info.groups, info.name), " > "))
  Ok(Nil)
}
