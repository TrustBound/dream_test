import dream_test/matchers.{match_equal, require_match, should}
import dream_test/timing.{format_duration_ms, format_duration_us, now_ms, now_us}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("Timing", [
    it("format_duration_ms scales milliseconds and seconds", fn() {
      // Act
      let ms = format_duration_ms(42)

      // Assert
      ms
      |> should
      |> match_equal("42ms")
      |> require_match("expected 42ms")
    }),

    it("format_duration_ms formats 1500ms as seconds", fn() {
      // Act
      let actual_value = format_duration_ms(1500)

      // Assert
      actual_value
      |> should
      |> match_equal("1.5s")
      |> require_match("expected 1.5s")
    }),

    it("format_duration_us formats sub-millisecond values", fn() {
      // Act
      let actual_value = format_duration_us(500)

      // Assert
      actual_value
      |> should
      |> match_equal("0.5ms")
      |> require_match("expected 0.5ms")
    }),

    it("now_ms is monotonic (non-decreasing)", fn() {
      // Arrange
      let t1 = now_ms()
      let t2 = now_ms()

      // Act
      let ok = t2 >= t1

      // Assert
      ok
      |> should
      |> match_equal(True)
      |> require_match("expected now_ms to be monotonic")
    }),

    it("now_us is monotonic (non-decreasing)", fn() {
      // Arrange
      let t1 = now_us()
      let t2 = now_us()

      // Act
      let ok = t2 >= t1

      // Assert
      ok
      |> should
      |> match_equal(True)
      |> require_match("expected now_us to be monotonic")
    }),
  ])
}
