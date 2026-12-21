import dream_test/matchers.{succeed}
import dream_test/runner.{add_before_each_test, new, run}
import dream_test/suite.{type TestSuite}
import dream_test/types.{type RunReport, type TestInfo, get_full_name}
import dream_test/unit.{describe, it}
import gleam/io.{println}
import gleam/string.{join}

pub fn tests() -> TestSuite {
  describe("Example", [
    it("works", fn() {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}

pub fn log_test(info: TestInfo) -> Result(Nil, String) {
  let name = join(get_full_name(info.groups, info.name), " > ")
  println("starting " <> name)
  Ok(Nil)
}

pub fn main() -> RunReport {
  new([tests()])
  |> add_before_each_test(log_test)
  |> run()
}
