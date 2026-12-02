import dream_test/coverage/html.{page_path}

pub fn page_path_with_space() -> String {
  page_path("src/app/my cart.gleam")
  // -> "files/src/app/my~20cart.gleam.html"
}
