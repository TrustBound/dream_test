import dream_test/internal/coverage/format.{escape_markup}

pub fn escaped_comparison() -> String {
  escape_markup("a < b && c")
  // -> "a &lt; b &amp;&amp; c"
}
