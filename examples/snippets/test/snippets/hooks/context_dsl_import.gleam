import dream_test/context.{value}
import dream_test/matchers.{succeed}
import dream_test/unit_context.{describe, it}

pub fn tests() {
  describe("unit_context DSL", value(0), [
    it("receives the context", fn(_context: Int) {
      // Act
      let outcome = succeed()

      // Assert
      Ok(outcome)
    }),
  ])
}
