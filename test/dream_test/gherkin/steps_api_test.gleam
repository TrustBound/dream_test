import dream_test/gherkin/step_trie.{
  type StepMatch, CapturedFloat, CapturedInt, CapturedString, CapturedWord,
  StepMatch,
}
import dream_test/gherkin/steps.{
  type StepContext, type StepDefinition, Action, Check, capture_count, find_step,
  get_float, get_int, get_string, get_word, given, new, then, validate, when,
}
import dream_test/gherkin/types.{GivenPhase, ThenPhase, WhenPhase} as _
import dream_test/matchers.{be_equal, fail_with, or_fail_with, should}
import dream_test/types.{type AssertionResult, AssertionOk} as _
import dream_test/unit.{describe, it}
import gleam/result

pub fn tests() {
  describe("dream_test/gherkin/steps", [
    it("find_step captures two values for {int} and {word}", fn() {
      // Arrange
      let registry =
        new(initial: Nil)
        |> given("I have {int} items of {word}", steps_test_action)

      // Act
      let result = find_step(registry, GivenPhase, "I have 3 items of apples")

      // Assert
      case result {
        Ok(StepMatch(_handler, captures)) ->
          capture_count(captures)
          |> should
          |> be_equal(2)
          |> or_fail_with("should have 2 captures")
        Error(msg) -> Ok(fail_with(msg))
      }
    }),

    it("get_int extracts captured {int}", fn() {
      // Arrange
      let registry =
        new(initial: Nil)
        |> given("I have {int} items of {word}", steps_test_action)

      // Act
      let result = find_step(registry, GivenPhase, "I have 3 items of apples")

      // Assert
      case result {
        Ok(StepMatch(_handler, captures)) ->
          get_int(captures, 0)
          |> should
          |> be_equal(Ok(3))
          |> or_fail_with("first capture should be int 3")
        Error(msg) -> Ok(fail_with(msg))
      }
    }),

    it("get_word extracts captured {word}", fn() {
      // Arrange
      let registry =
        new(initial: Nil)
        |> given("I have {int} items of {word}", steps_test_action)

      // Act
      let result = find_step(registry, GivenPhase, "I have 3 items of apples")

      // Assert
      case result {
        Ok(StepMatch(_handler, captures)) ->
          get_word(captures, 1)
          |> should
          |> be_equal(Ok("apples"))
          |> or_fail_with("second capture should be word apples")
        Error(msg) -> Ok(fail_with(msg))
      }
    }),

    it("get_string extracts {string} without quotes", fn() {
      // Arrange
      let registry =
        new(initial: Nil)
        |> given("I say {string}", steps_test_action)

      // Act
      let result = find_step(registry, GivenPhase, "I say \"hello\"")

      // Assert
      case result {
        Ok(StepMatch(_handler, captures)) ->
          get_string(captures, 0)
          |> should
          |> be_equal(Ok("hello"))
          |> or_fail_with("string capture should be unquoted")
        Error(msg) -> Ok(fail_with(msg))
      }
    }),

    it("find_step returns Error for undefined steps", fn() {
      let registry = new(initial: Nil)
      case find_step(registry, GivenPhase, "I do not exist") {
        Ok(_) -> Ok(fail_with("expected undefined step error"))
        Error(_msg) -> Ok(AssertionOk)
      }
    }),

    it("get_int returns Error when capture index is out of bounds", fn() {
      get_int([], 0)
      |> should
      |> be_equal(Error("No capture at index 0: the step has no captures"))
      |> or_fail_with("an empty list has no capture")
    }),

    it("get_int names the one capture a step has", fn() {
      get_int([CapturedInt(1)], 1)
      |> should
      |> be_equal(Error("No capture at index 1: the step has 1 capture"))
      |> or_fail_with("the error should give the capture count")
    }),

    it("get_int names the number of captures a step has", fn() {
      get_int([CapturedInt(1), CapturedInt(2)], 2)
      |> should
      |> be_equal(Error("No capture at index 2: the step has 2 captures"))
      |> or_fail_with("the error should give the capture count")
    }),

    it("get_int names a captured float in its Error", fn() {
      get_int([CapturedFloat(2.5)], 0)
      |> should
      |> be_equal(Error("Capture 0 is the float 2.5, not an integer"))
      |> or_fail_with("the error should show the float")
    }),

    it("get_int names a captured string in its Error", fn() {
      get_int([CapturedString("s")], 0)
      |> should
      |> be_equal(Error("Capture 0 is the string \"s\", not an integer"))
      |> or_fail_with("the error should show the string")
    }),

    it("find_step names a Then step in the undefined step error", fn() {
      find_step(new(initial: Nil), ThenPhase, "x")
      |> should
      |> be_equal(Error("Undefined step: Then x"))
      |> or_fail_with("the error should name the Then phase")
    }),

    it("find_step names a When step in the undefined step error", fn() {
      find_step(new(initial: Nil), WhenPhase, "x")
      |> should
      |> be_equal(Error("Undefined step: When x"))
      |> or_fail_with("the error should name the When phase")
    }),

    it("find_step does not match a definition of another phase", fn() {
      new(initial: Nil)
      |> given("a b", steps_test_action)
      |> find_step(ThenPhase, "a b")
      |> result.map(capture_count_of)
      |> should
      |> be_equal(Error("Undefined step: Then a b"))
      |> or_fail_with("a Given definition should not match a Then step")
    }),

    it("find_step returns the duplicate step definition error", fn() {
      new(initial: Nil)
      |> given("a b", steps_test_action)
      |> given("a b", steps_test_action)
      |> find_step(GivenPhase, "a b")
      |> result.map(capture_count_of)
      |> should
      |> be_equal(Error(
        "Duplicate step definition: Given \"a b\" is already defined. Each pattern can have one definition for each of Given, When and Then.",
      ))
      |> or_fail_with("a duplicate should make find_step fail")
    }),

    it("find_step gives a Given definition as an action", fn() {
      new(initial: Nil)
      |> given("a b", steps_test_action)
      |> find_step(GivenPhase, "a b")
      |> result.map(definition_kind)
      |> should
      |> be_equal(Ok("action"))
      |> or_fail_with("a Given definition should be an action")
    }),

    it("find_step gives a When definition as an action", fn() {
      new(initial: Nil)
      |> when("a b", steps_test_action)
      |> find_step(WhenPhase, "a b")
      |> result.map(definition_kind)
      |> should
      |> be_equal(Ok("action"))
      |> or_fail_with("a When definition should be an action")
    }),

    it("find_step gives a Then definition as a check", fn() {
      new(initial: Nil)
      |> then("a b", steps_test_check)
      |> find_step(ThenPhase, "a b")
      |> result.map(definition_kind)
      |> should
      |> be_equal(Ok("check"))
      |> or_fail_with("a Then definition should be a check")
    }),

    it("validate returns Ok for a registry without duplicates", fn() {
      new(initial: Nil)
      |> given("a b", steps_test_action)
      |> when("a b", steps_test_action)
      |> then("a b", steps_test_check)
      |> validate
      |> should
      |> be_equal(Ok(Nil))
      |> or_fail_with("one pattern in three phases is not a duplicate")
    }),

    it("validate gives one line for each duplicate in registration order", fn() {
      new(initial: Nil)
      |> given("a b", steps_test_action)
      |> given("a b", steps_test_action)
      |> then("c", steps_test_check)
      |> then("c", steps_test_check)
      |> validate
      |> should
      |> be_equal(Error(
        "Duplicate step definition: Given \"a b\" is already defined. Each pattern can have one definition for each of Given, When and Then.\nDuplicate step definition: Then \"c\" is already defined. Each pattern can have one definition for each of Given, When and Then.",
      ))
      |> or_fail_with("each duplicate should have its own line")
    }),

    it("get_int returns Error for a capture that is not an int", fn() {
      get_int([CapturedWord("a")], 0)
      |> should
      |> be_equal(Error("Capture 0 is the word \"a\", not an integer"))
      |> or_fail_with("a word is not an int")
    }),

    it("get_float extracts a captured float", fn() {
      get_float([CapturedFloat(1.5)], 0)
      |> should
      |> be_equal(Ok(1.5))
      |> or_fail_with("the float should come back")
    }),

    it("get_float returns Error for a capture that is not a float", fn() {
      get_float([CapturedInt(1)], 0)
      |> should
      |> be_equal(Error("Capture 0 is the integer 1, not a float"))
      |> or_fail_with("an int is not a float")
    }),

    it("get_float returns Error when capture index is out of bounds", fn() {
      get_float([], 0)
      |> should
      |> be_equal(Error("No capture at index 0: the step has no captures"))
      |> or_fail_with("an empty list has no capture")
    }),

    it("get_string accepts a captured word", fn() {
      get_string([CapturedWord("w")], 0)
      |> should
      |> be_equal(Ok("w"))
      |> or_fail_with("a word should count as a string")
    }),

    it("get_string returns Error for a capture that is not a string", fn() {
      get_string([CapturedInt(1)], 0)
      |> should
      |> be_equal(Error("Capture 0 is the integer 1, not a string"))
      |> or_fail_with("an int is not a string")
    }),

    it("get_string returns Error when capture index is out of bounds", fn() {
      get_string([], 0)
      |> should
      |> be_equal(Error("No capture at index 0: the step has no captures"))
      |> or_fail_with("an empty list has no capture")
    }),

    it("get_word accepts a captured string", fn() {
      get_word([CapturedString("s")], 0)
      |> should
      |> be_equal(Ok("s"))
      |> or_fail_with("a string should count as a word")
    }),

    it("get_word returns Error for a capture that is not a word", fn() {
      get_word([CapturedInt(1)], 0)
      |> should
      |> be_equal(Error("Capture 0 is the integer 1, not a word"))
      |> or_fail_with("an int is not a word")
    }),

    it("get_word returns Error when capture index is out of bounds", fn() {
      get_word([], 0)
      |> should
      |> be_equal(Error("No capture at index 0: the step has no captures"))
      |> or_fail_with("an empty list has no capture")
    }),
  ])
}

fn steps_test_action(state: Nil, _context: StepContext) -> Result(Nil, String) {
  Ok(state)
}

fn steps_test_check(
  _state: Nil,
  _context: StepContext,
) -> Result(AssertionResult, String) {
  Ok(AssertionOk)
}

fn definition_kind(matched: StepMatch(StepDefinition(Nil))) -> String {
  case matched.handler {
    Action(_) -> "action"
    Check(_) -> "check"
  }
}

fn capture_count_of(matched: StepMatch(StepDefinition(Nil))) -> Int {
  capture_count(matched.captures)
}
