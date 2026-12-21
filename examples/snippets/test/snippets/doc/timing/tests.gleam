import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionOk}
import dream_test/unit.{describe, it}
import snippets/doc/timing/format_duration_ms.{formats_forty_two_milliseconds}
import snippets/doc/timing/format_duration_us.{formats_half_a_millisecond}
import snippets/doc/timing/module.{formats_one_and_a_half_seconds}
import snippets/doc/timing/now_ms.{now_ms_never_goes_back}
import snippets/doc/timing/now_us.{now_us_never_goes_back}

pub fn tests() {
  describe("Doc examples: timing", [
    it("formats_one_and_a_half_seconds passes", fn() {
      // Act
      let result = formats_one_and_a_half_seconds()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected formats_one_and_a_half_seconds to pass")
    }),
    it("formats_forty_two_milliseconds passes", fn() {
      // Act
      let result = formats_forty_two_milliseconds()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected formats_forty_two_milliseconds to pass")
    }),
    it("formats_half_a_millisecond passes", fn() {
      // Act
      let result = formats_half_a_millisecond()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected formats_half_a_millisecond to pass")
    }),
    it("now_ms_never_goes_back passes", fn() {
      // Act
      let result = now_ms_never_goes_back()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected now_ms_never_goes_back to pass")
    }),
    it("now_us_never_goes_back passes", fn() {
      // Act
      let result = now_us_never_goes_back()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected now_us_never_goes_back to pass")
    }),
  ])
}
