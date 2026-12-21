import dream_test/gherkin/discover.{features, find_files, load}
import dream_test/matchers.{
  contain, match_length, match_ok, require_match, should,
}
import dream_test/unit.{describe, it}

pub fn tests() {
  describe("Gherkin discovery", [
    it("list_files returns matching .feature file paths", fn() {
      // Act
      let actual_value =
        features("test/*.feature")
        |> find_files()

      // Assert
      actual_value
      |> should
      |> match_ok()
      |> contain("test/cart.feature")
      |> require_match("expected list_files to include test/cart.feature")
    }),
    it("load returns parsed features (and collects errors)", fn() {
      // Act
      let result = features("test/*.feature") |> load()

      // Assert
      result.features
      |> should
      |> match_length(1)
      |> require_match("expected one parsed feature")
    }),
  ])
}
