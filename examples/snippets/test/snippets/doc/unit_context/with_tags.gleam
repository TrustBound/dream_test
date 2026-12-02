import dream_test/context.{value}
import dream_test/matchers.{succeed}
import dream_test/reporters/bdd
import dream_test/reporters/progress
import dream_test/runner.{
  exit_on_failure, progress_reporter, results_reporters, run,
}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit_context.{describe, group, it, with_tags}

pub type Context {
  Context(counter: Int)
}

pub fn suite() -> TestSuite {
  describe("Tagging context-aware tests", value(Context(counter: 0)), [
    group("group tagged slow", [
      it("inherits the group tag", fn(_context: Context) { Ok(succeed()) }),
    ])
      |> with_tags(["slow"]),
    it("can tag an individual test", fn(_context: Context) { Ok(succeed()) })
      |> with_tags(["unit_context", "fast"]),
    it("untagged tests still work", fn(_context: Context) { Ok(succeed()) }),
  ])
}

pub fn main() -> RunReport {
  runner.new([suite()])
  |> progress_reporter(progress.new())
  |> results_reporters([bdd.new()])
  |> exit_on_failure()
  |> run()
}
