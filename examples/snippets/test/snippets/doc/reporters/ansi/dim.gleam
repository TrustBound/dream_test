import dream_test/reporters/ansi.{dim}

pub fn dim_duration() -> String {
  dim("12ms")
  // -> "\u{1b}[2m12ms\u{1b}[0m"
}
