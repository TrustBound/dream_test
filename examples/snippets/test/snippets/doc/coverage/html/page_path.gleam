import dream_test/coverage_reports/html.{get_page_path}

pub fn page_path_with_space() -> String {
  get_page_path("src/app/my cart.gleam")
  // -> "files/src/app/my~20cart.gleam.html"
}
