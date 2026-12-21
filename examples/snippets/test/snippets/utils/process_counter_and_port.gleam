import dream_test/matchers.{match_between, match_equal, require_match, should}
import dream_test/process.{
  format_start_error, get_count, increment, start_counter, unique_port,
}
import dream_test/unit.{describe, it}
import gleam/result.{map_error, try}

pub fn tests() {
  describe("Process helpers", [
    it("start_counter + increment + get_count work", fn() {
      // Arrange
      use counter <- try(start_counter() |> map_error(format_start_error))
      increment(counter)
      increment(counter)

      // Act
      let actual_value = get_count(counter)

      // Assert
      actual_value
      |> should
      |> match_equal(2)
      |> require_match("expected counter to be 2")
    }),

    it("unique_port returns a value in the safe range", fn() {
      // Act
      let actual_value = unique_port()

      // Assert
      actual_value
      |> should
      |> match_between(10_000, 60_000)
      |> require_match("expected unique_port to be within 10k..60k")
    }),
  ])
}
