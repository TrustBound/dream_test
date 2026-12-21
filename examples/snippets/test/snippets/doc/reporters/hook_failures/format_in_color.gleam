import dream_test/reporters/hook_failures.{format_in_color}
import dream_test/types.{type RunReport, get_hook_failures}
import gleam/io.{print}

pub fn print_hook_failures_in_color(report: RunReport) -> Nil {
  print(format_in_color(get_hook_failures(report)))
}
