import dream_test/reporters/summary.{format_in_color}
import dream_test/types.{type RunReport}
import gleam/io.{print}

pub fn print_summary_in_color(report: RunReport) -> Nil {
  print(format_in_color(report))
}
