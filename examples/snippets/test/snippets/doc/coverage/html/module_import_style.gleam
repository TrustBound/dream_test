import dream_test/coverage_reports/html.{get_page_path}

pub fn page_of_cart_file() -> String {
  get_page_path("src/app/cart.gleam")
  // -> "files/src/app/cart.gleam.html"
}
