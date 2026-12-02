import dream_test/matchers.{succeed}
import dream_test/reporters/bdd
import dream_test/runner.{
  after_all_suites, before_all_suites, before_each_suite, before_each_test,
  exit_on_failure, max_concurrency, results_reporters, run,
}
import dream_test/types.{type SuiteInfo, type TestInfo, full_name}
import dream_test/unit.{describe, it}
import gleam/int.{to_string}
import gleam/io.{println}
import gleam/list.{length}
import gleam/string.{join}

pub fn cart_tests() {
  describe("Cart", [
    it("starts empty", fn() { Ok(succeed()) }),
    it("adds an item", fn() { Ok(succeed()) }),
  ])
}

pub fn checkout_tests() {
  describe("Checkout", [
    it("charges the card", fn() { Ok(succeed()) }),
  ])
}

pub fn main() {
  runner.new([cart_tests(), checkout_tests()])
  |> max_concurrency(1)
  |> before_all_suites(start_database)
  |> after_all_suites(stop_database)
  |> before_each_suite(create_schema)
  |> before_each_test(log_test)
  |> results_reporters([bdd.new()])
  |> exit_on_failure()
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
  println("    run " <> join(full_name(info.groups, info.name), " > "))
  Ok(Nil)
}
