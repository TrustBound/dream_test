import dream_test/discover.{list_modules, tests}

pub fn main() -> Result(List(String), String) {
  tests("snippets/unit/**.gleam")
  |> list_modules()
}
