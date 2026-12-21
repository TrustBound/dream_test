import dream_test/matchers.{match_at_least, match_equal, require_match, should}
import dream_test/timing.{format_duration_ms, format_duration_us, now_ms, now_us}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("dream_test/timing", [
    it("format_duration_ms formats common ranges", fn() {
      // Act
      let actual_value = format_duration_ms(0)

      // Assert
      actual_value
      |> should
      |> match_equal("0ms")
      |> require_match("0ms should format as 0ms")
    }),

    it("format_duration_us formats common ranges", fn() {
      // Act
      let actual_value = format_duration_us(500)

      // Assert
      actual_value
      |> should
      |> match_equal("0.5ms")
      |> require_match("500us should format as 0.5ms")
    }),

    it("format_duration_us formats a negative duration as zero", fn() {
      // Act
      let actual_value = format_duration_us(-500)

      // Assert
      actual_value
      |> should
      |> match_equal("0.0ms")
      |> require_match("-500us should format as 0.0ms")
    }),

    it("format_duration_us formats a negative duration over 1ms as zero", fn() {
      // Act
      let actual_value = format_duration_us(-1500)

      // Assert
      actual_value
      |> should
      |> match_equal("0.0ms")
      |> require_match("-1500us should format as 0.0ms")
    }),

    it("format_duration_ms formats a duration in minutes and seconds", fn() {
      // Act
      let actual_value = format_duration_ms(90_000)

      // Assert
      actual_value
      |> should
      |> match_equal("1m 30s")
      |> require_match("90_000 should format as 1m 30s")
    }),

    it("format_duration_ms formats a duration in whole minutes", fn() {
      // Act
      let actual_value = format_duration_ms(120_000)

      // Assert
      actual_value
      |> should
      |> match_equal("2m")
      |> require_match("120_000 should format as 2m")
    }),

    it("format_duration_ms formats a duration in hours and minutes", fn() {
      // Act
      let actual_value = format_duration_ms(5_400_000)

      // Assert
      actual_value
      |> should
      |> match_equal("1h 30m")
      |> require_match("5_400_000 should format as 1h 30m")
    }),

    it("format_duration_ms formats a duration in whole hours", fn() {
      // Act
      let actual_value = format_duration_ms(3_600_000)

      // Assert
      actual_value
      |> should
      |> match_equal("1h")
      |> require_match("3_600_000 should format as 1h")
    }),

    it(
      "format_duration_us formats a duration over 1ms with the ms format",
      fn() {
        // Act
        let actual_value = format_duration_us(1_500_000)

        // Assert
        actual_value
        |> should
        |> match_equal("1.5s")
        |> require_match("1_500_000 should format as 1.5s")
      },
    ),

    it("now_ms is monotonic", fn() {
      // Arrange
      let a = now_ms()

      // Act
      let b = now_ms()

      // Assert
      b
      |> should
      |> match_at_least(a)
      |> require_match("expected a monotonic reading")
    }),

    it("now_us is monotonic", fn() {
      // Arrange
      let a = now_us()

      // Act
      let b = now_us()

      // Assert
      b
      |> should
      |> match_at_least(a)
      |> require_match("expected a monotonic reading")
    }),
  ])
}
