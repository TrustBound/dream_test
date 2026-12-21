import dream_test/discover.{type DiscoveryError, find_modules, tests}

pub fn main() -> Result(List(String), DiscoveryError) {
  tests("snippets/unit/**.gleam")
  |> find_modules()
}
