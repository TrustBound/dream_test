import dream_test/discover.{type LoadResult, load, tests}

pub fn load_unit_snippets() -> LoadResult {
  tests("snippets/unit/**.gleam")
  |> load()
}
