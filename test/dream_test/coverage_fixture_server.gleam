//// A fixture server that measures its own coverage, for
//// test/dream_test/runner_coverage_test.gleam.
////
//// `coverage_runner_mains.server_coverage_merged` starts it in its own `erl`
//// process, the way integration tests start an application server. It reads
//// one request per line from standard input and writes one reply per line:
////
//// - `classify`: calls `sample.classify(1)`
//// - `answer`: calls `deep.answer()`
//// - `stop` (or the end of standard input): finishes coverage, which writes
////   the LCOV file, and replies `stopped`
////
//// The test run then merges the LCOV file with `coverage.merge_lcov`. This
//// module follows the recipe in the `dream_test/coverage` docs, "Coverage
//// from other BEAM instances".

import coverage_fixtures/nested/deep.{answer}
import coverage_fixtures/sample.{classify}
import dream_test/coverage.{
  type CoverageSession, finish, new, set_lcov_path, set_source_directory, start,
}
import dream_test/reporters/coverage.{format_coverage_error} as _
import gleam/int.{to_string}
import gleam/io.{println}

/// The LCOV file the server writes when it stops.
pub fn lcov_path() -> String {
  "build/coverage/servers/fixture_server.info"
}

/// Start coverage, then serve requests until `stop`.
pub fn main() -> Nil {
  let config =
    new()
    |> set_source_directory("test/coverage_fixtures")
    |> set_lcov_path(lcov_path())
  case start(config) {
    Ok(session) -> serve(session)
    Error(error) ->
      println("coverage did not start: " <> format_coverage_error(error))
  }
}

@external(erlang, "dream_test_coverage_test_ffi", "read_line")
fn read_line() -> Result(String, Nil)

fn serve(session: CoverageSession) -> Nil {
  case read_line() {
    Ok("classify") -> reply_then_serve(session, classify(1))
    Ok("answer") -> reply_then_serve(session, to_string(answer()))
    Ok("stop") | Error(Nil) -> stop(session)
    Ok(request) -> reply_then_serve(session, "unknown request: " <> request)
  }
}

fn reply_then_serve(session: CoverageSession, reply: String) -> Nil {
  println(reply)
  serve(session)
}

/// The server's stop path: finish coverage before the BEAM halts, so the
/// LCOV file is written.
fn stop(session: CoverageSession) -> Nil {
  case finish(session) {
    Ok(_report) -> println("stopped")
    Error(error) -> println("coverage failed: " <> format_coverage_error(error))
  }
}
