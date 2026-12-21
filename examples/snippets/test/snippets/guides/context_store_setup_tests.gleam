import dream_test/matchers.{match_equal, match_ok, require_match, should}
import dream_test/unit.{describe, it}
import gleam/erlang/process.{call, send}
import gleam/result.{try}
import snippets/guides/context_store.{Get, Put, start_store, stop_store}

pub fn tests() {
  describe("The user store setup", [
    it("starts a store that keeps what it gets", fn() {
      // Arrange
      use store <- try(start_store())
      send(store, Put(7, "Grace"))

      // Act
      let found = call(store, 1000, Get(7, _))
      use Nil <- try(stop_store(store))

      // Assert
      found
      |> should
      |> match_equal(Ok("Grace"))
      |> require_match("the new store should give back user 7")
    }),
    it("stops the store in the teardown", fn() {
      // Arrange
      use store <- try(start_store())

      // Act
      let stopped = stop_store(store)

      // Assert
      stopped
      |> should
      |> match_ok()
      |> match_equal(Nil)
      |> require_match("the teardown should succeed")
    }),
  ])
}
