import dream_test/reporters/ansi.{magenta}

pub fn magenta_skipped() -> String {
  magenta("Skipped")
  // -> "\u{1b}[35mSkipped\u{1b}[0m"
}
