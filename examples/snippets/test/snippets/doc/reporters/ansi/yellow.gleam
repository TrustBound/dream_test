import dream_test/reporters/ansi.{yellow}

pub fn yellow_percent() -> String {
  yellow("90.0%")
  // -> "\u{1b}[33m90.0%\u{1b}[0m"
}
