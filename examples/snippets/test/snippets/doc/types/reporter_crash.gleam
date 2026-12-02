import dream_test/types.{type ReporterCrash, ReporterCrash}

pub fn second_reporter_crash() -> ReporterCrash {
  ReporterCrash(position: 2, reason: "error:badarith")
}
