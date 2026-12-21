//// Check the 4.x matcher names in addition to the complete published rules.
//// Keep the 3.x names for projects that are migrating one file at a time.

import dream_quality/command.{run_command_line}
import dream_quality/rules/tests.{no_compared_bool, no_lost_assertion}
import dream_quality/standards.{add_rule, create_standards, set_root}

pub fn main() -> Nil {
  create_standards()
  |> set_root("..")
  |> add_rule(
    no_lost_assertion(assertions: [
      "dream_test/matchers.or_fail_with",
      "dream_test/matchers.require_match",
    ]),
  )
  |> add_rule(
    no_compared_bool(
      matchers: [
        "dream_test/matchers.be_true",
        "dream_test/matchers.be_false",
        "dream_test/matchers.match_true",
        "dream_test/matchers.match_false",
      ],
      steps: ["dream_test/matchers.should"],
    ),
  )
  |> run_command_line
}
