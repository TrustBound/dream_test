import dream_test/matchers.{match_equal, require_match, should}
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

pub fn tests() -> TestSuite {
  describe("ResultsReporter", [
    it("has the variant Custom", fn() {
      // Act
      let actual_value = reporter_name(Custom(render: render_nothing))

      // Assert
      actual_value
      |> should
      |> match_equal("custom")
      |> require_match("expected the name of the Custom variant")
    }),
  ])
}

fn render_nothing(_report: RunReport) -> String {
  ""
}
