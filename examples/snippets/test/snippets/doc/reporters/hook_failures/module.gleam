import dream_test/internal/reporters/hook_failures.{format}
import dream_test/types.{type RunReport, report_hook_failures}

pub fn hook_failure_section(report: RunReport) -> String {
  format(report_hook_failures(report))
  // -> "Setup and teardown failures:\n  after_all in Database\n    could not drop the schema\n"
}
