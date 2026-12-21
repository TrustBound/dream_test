//// Observe completed tests through the public runner and its output channel.

import dream_test/reporters/progress
import dream_test/runner.{
  Output, output, run, set_progress_reporter, set_results_reporters,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type Status, type TestResult, get_full_name, get_tests}
import gleam/erlang/process.{type Subject, new_subject, receive, send}
import gleam/list.{map}
import gleam/string.{contains}

/// Return the test names and statuses together with the observed completion count.
pub fn run_with_progress(
  suite: TestSuite,
  expected: String,
) -> #(List(#(List(String), Status)), Bool) {
  let messages = new_subject()
  let results =
    runner.new([suite])
    |> set_progress_reporter(progress.new())
    |> set_results_reporters([])
    |> output(Output(send(messages, _), send(messages, _)))
    |> run()
    |> get_tests()
    |> map(get_outcome)
  #(results, has_count(messages, expected))
}

fn get_outcome(result: TestResult) -> #(List(String), Status) {
  #(get_full_name(result.groups, result.name), result.status)
}

fn has_count(messages: Subject(String), expected: String) -> Bool {
  case receive(messages, 0) {
    Error(Nil) -> False
    Ok(text) -> contains(text, expected) || has_count(messages, expected)
  }
}
