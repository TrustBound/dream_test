import dream_test/discover.{type LoadResult, load, tests}

pub fn main() -> LoadResult {
  tests("snippets/unit/**.gleam")
  |> load()
}
