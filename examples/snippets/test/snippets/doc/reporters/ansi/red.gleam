import dream_test/reporters/ansi.{red}

pub fn red_failed() -> String {
  red("Failed")
  // -> "\u{1b}[31mFailed\u{1b}[0m"
}
