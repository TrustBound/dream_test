import dream_test/reporters/json.{render}
import dream_test/reporters/types.{JsonReporterConfig} as _
import dream_test/types.{type RunReport}

pub fn render_compact_json(report: RunReport) -> String {
  render(config: JsonReporterConfig(pretty: False), report: report)
}
