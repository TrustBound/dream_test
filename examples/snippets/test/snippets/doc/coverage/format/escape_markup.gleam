import dream_test/coverage_reports/text.{format_safe_markup}

pub fn escaped_comparison() -> String {
  format_safe_markup("a < b && c")
  // -> "a &lt; b &amp;&amp; c"
}
