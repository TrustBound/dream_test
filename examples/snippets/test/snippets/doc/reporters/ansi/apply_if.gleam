import dream_test/reporters/ansi.{apply_if, red}

pub fn red_when_enabled() -> String {
  apply_if(enabled: True, style: red, text: "Failed")
  // -> "\u{1b}[31mFailed\u{1b}[0m"
}

pub fn plain_when_disabled() -> String {
  apply_if(enabled: False, style: red, text: "Failed")
  // -> "Failed"
}
