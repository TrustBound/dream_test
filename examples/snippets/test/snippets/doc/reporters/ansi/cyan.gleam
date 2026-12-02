import dream_test/reporters/ansi.{cyan}

pub fn cyan_feature() -> String {
  cyan("Feature")
  // -> "\u{1b}[36mFeature\u{1b}[0m"
}
