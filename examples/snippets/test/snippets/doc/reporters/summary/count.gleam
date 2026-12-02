import dream_test/reporters/summary.{count}
import dream_test/types.{type RunReport}

pub fn failed_count(report: RunReport) -> Int {
  let counts = count(report)
  counts.failed
  // -> 1
}
