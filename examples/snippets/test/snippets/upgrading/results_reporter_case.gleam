import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/reporters/types.{type ResultsReporter, Bdd, Custom, Json} as _
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport}
import dream_test/unit.{describe, it}

pub fn reporter_name(reporter: ResultsReporter) -> String {
  case reporter {
    Bdd(_) -> "bdd"
    Json(_) -> "json"
    Custom(render: _) -> "custom"
  }
}

fn render_nothing(_report: RunReport) -> String {
  ""
}

pub fn tests() -> TestSuite {
  describe("ResultsReporter", [
    it("has the variant Custom", fn() {
      reporter_name(Custom(render: render_nothing))
      |> should
      |> be_equal("custom")
      |> or_fail_with("expected the name of the Custom variant")
    }),
  ])
}
