import dream_test/matchers.{match_equal, require_match, should}
import dream_test/process.{Port}
import dream_test/types.{type AssertionResult}

pub fn port_holds_its_number() -> Result(AssertionResult, String) {
  Port(1234)
  |> should
  |> match_equal(Port(1234))
  |> require_match("expected PortSelection to be constructible")
}
