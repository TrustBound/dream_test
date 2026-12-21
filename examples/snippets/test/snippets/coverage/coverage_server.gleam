import dream_test/coverage.{
  add_lcov_source, finish, get_lcov_file, set_lcov_path, start,
}
import dream_test/file.{delete, error_to_string}
import dream_test/matchers.{match_equal, require_match, should, succeed}
import dream_test/runner.{run, set_exit_on_failure}
import dream_test/unit.{after_all, before_all, describe, it}
import gleam/io.{println}
import gleam/option.{Some}
import gleam/result.{map_error}

// The server: it measures itself and writes an LCOV file when it stops.

pub fn server_main() {
  let config =
    coverage.new()
    |> set_lcov_path("build/coverage/servers/app.info")
  let assert Ok(session) = start(config)
  serve_until_stop_requested()
  let assert Ok(_) = finish(session)
}

// The test run: it starts the server, stops it, and merges its LCOV file.

pub fn app_tests() {
  describe("app", [
    before_all(fn() {
      delete("build/coverage/servers/app.info")
      |> map_error(error_to_string)
    }),
    before_all(start_server),
    after_all(stop_server_and_wait_for_exit),
    it("serves the home page", get_home_page),
  ])
}

pub fn main() {
  runner.new([app_tests()])
  |> runner.coverage(
    coverage.new()
    |> add_lcov_source("build/coverage/servers/*.info"),
  )
  |> set_exit_on_failure()
  |> run()
}

pub fn tests() {
  describe("Coverage from a server", [
    it("writes the server LCOV file to its own path", fn() {
      // Act
      let actual_value =
        coverage.new()
        |> set_lcov_path("build/coverage/servers/app.info")
        |> get_lcov_file()

      // Assert
      actual_value
      |> should
      |> match_equal(Some("build/coverage/servers/app.info"))
      |> require_match(
        "the server should write build/coverage/servers/app.info",
      )
    }),
  ])
}

fn serve_until_stop_requested() -> Nil {
  println("Serving until a stop request comes")
}

fn start_server() -> Result(Nil, String) {
  Ok(Nil)
}

fn stop_server_and_wait_for_exit() -> Result(Nil, String) {
  Ok(Nil)
}

fn get_home_page() {
  // Act
  let outcome = succeed()

  // Assert
  Ok(outcome)
}
