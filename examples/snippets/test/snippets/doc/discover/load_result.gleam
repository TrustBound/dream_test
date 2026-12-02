import dream_test/discover.{LoadResult, load, tests}
import dream_test/suite.{type TestSuite}

pub fn loaded_suites() -> List(TestSuite) {
  let LoadResult(suites: suites, errors: _errors) =
    tests("snippets/**.gleam")
    |> load()
  suites
}
