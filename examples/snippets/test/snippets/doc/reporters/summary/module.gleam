import dream_test/reporters/summary.{format}
import dream_test/types.{type RunReport}

pub fn summary_line(report: RunReport) -> String {
  format(report)
  // -> "Summary: 3 run, 1 failed, 2 passed in 12ms\n"
}
