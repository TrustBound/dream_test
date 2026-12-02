import dream_test/reporters/ansi.{bold}

pub fn bold_failures() -> String {
  bold("Failures:")
  // -> "\u{1b}[1mFailures:\u{1b}[0m"
}
