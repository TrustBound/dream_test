import dream_test/coverage/html.{page_path}

pub fn page_of_cart_file() -> String {
  page_path("src/app/cart.gleam")
  // -> "files/src/app/cart.gleam.html"
}
