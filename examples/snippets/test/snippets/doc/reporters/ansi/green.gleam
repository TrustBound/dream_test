import dream_test/reporters/ansi.{green}

pub fn green_percent() -> String {
  green("100.0%")
  // -> "\u{1b}[32m100.0%\u{1b}[0m"
}
