import dream_test/coverage.{finish, lcov_file, lcov_path, merge_lcov, start}
import dream_test/file.{delete, error_to_string}
import dream_test/matchers.{be_equal, or_fail_with, should, succeed}
import dream_test/runner.{exit_on_failure, run}
import dream_test/unit.{after_all, before_all, describe, it}
import gleam/io.{println}
import gleam/option.{Some}
import gleam/result.{map_error}

// The server: it measures itself and writes an LCOV file when it stops.

pub fn server_main() {
  let config =
    coverage.new()
    |> lcov_path("build/coverage/servers/app.info")
  let assert Ok(session) = start(config)
  serve_until_stop_requested()
  let assert Ok(_) = finish(session)
}

fn serve_until_stop_requested() -> Nil {
  println("Serving until a stop request comes")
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
    |> merge_lcov("build/coverage/servers/*.info"),
  )
  |> exit_on_failure()
  |> run()
}

fn start_server() -> Result(Nil, String) {
  Ok(Nil)
}

fn stop_server_and_wait_for_exit() -> Result(Nil, String) {
  Ok(Nil)
}

fn get_home_page() {
  Ok(succeed())
}

pub fn tests() {
  describe("Coverage from a server", [
    it("writes the server LCOV file to its own path", fn() {
      coverage.new()
      |> lcov_path("build/coverage/servers/app.info")
      |> lcov_file()
      |> should
      |> be_equal(Some("build/coverage/servers/app.info"))
      |> or_fail_with("the server should write build/coverage/servers/app.info")
    }),
  ])
}
