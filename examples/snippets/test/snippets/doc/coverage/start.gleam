import dream_test/coverage.{
  type CoverageError, type CoverageSession, new, source_directory, start,
}

pub fn start_in_missing_directory() -> Result(CoverageSession, CoverageError) {
  new()
  |> source_directory("src/does_not_exist")
  |> start()
  // -> Error(SourceDirectoryNotFound("src/does_not_exist"))
}
