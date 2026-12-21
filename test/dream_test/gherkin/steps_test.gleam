import dream_test/gherkin/step_trie.{
  type StepMatch, CapturedFloat, CapturedInt, CapturedString, CapturedWord,
  StepMatch,
}
import dream_test/gherkin/steps.{
  type StepContext, type StepDefinition, Action, Check, count_captures,
  find_step, format_step_error, get_float, get_int, get_string, get_word, given,
  new, then, validate, when,
}
import dream_test/gherkin/types.{GivenPhase, ThenPhase, WhenPhase} as _
import dream_test/matchers.{build_failure, match_equal, require_match, should}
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
      assert_capture_count(result)
    }),

    it("get_int extracts captured {int}", fn() {
      // Arrange
      let registry =
        new(initial: Nil)
        |> given("I have {int} items of {word}", steps_test_action)

      // Act
      let result = find_step(registry, GivenPhase, "I have 3 items of apples")

      // Assert
      assert_captured_integer(result)
    }),

    it("get_word extracts captured {word}", fn() {
      // Arrange
      let registry =
        new(initial: Nil)
        |> given("I have {int} items of {word}", steps_test_action)

      // Act
      let result = find_step(registry, GivenPhase, "I have 3 items of apples")

      // Assert
      assert_captured_word(result)
    }),

    it("get_string extracts {string} without quotes", fn() {
      // Arrange
      let registry =
        new(initial: Nil)
        |> given("I say {string}", steps_test_action)

      // Act
      let result = find_step(registry, GivenPhase, "I say \"hello\"")

      // Assert
      assert_captured_string(result)
    }),

    it("find_step returns Error for undefined steps", fn() {
      // Arrange
      let registry = new(initial: Nil)

      // Act
      let actual_value = find_step(registry, GivenPhase, "I do not exist")

      // Assert
      case actual_value {
        Ok(_) -> Ok(build_failure("expected undefined step error"))
        Error(_message) -> Ok(AssertionOk)
      }
    }),

    it("get_int returns Error when capture index is out of bounds", fn() {
      // Act
      let actual_value = get_int([], 0)

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("No capture at index 0: the step has no captures"))
      |> require_match("an empty list has no capture")
    }),

    it("get_int names the one capture a step has", fn() {
      // Act
      let actual_value = get_int([CapturedInt(1)], 1)

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("No capture at index 1: the step has 1 capture"))
      |> require_match("the error should give the capture count")
    }),

    it("get_int names the number of captures a step has", fn() {
      // Act
      let actual_value = get_int([CapturedInt(1), CapturedInt(2)], 2)

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("No capture at index 2: the step has 2 captures"))
      |> require_match("the error should give the capture count")
    }),

    it("get_int names a captured float in its Error", fn() {
      // Act
      let actual_value = get_int([CapturedFloat(2.5)], 0)

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("Capture 0 is the float 2.5, not an integer"))
      |> require_match("the error should show the float")
    }),

    it("get_int names a captured string in its Error", fn() {
      // Act
      let actual_value = get_int([CapturedString("s")], 0)

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("Capture 0 is the string \"s\", not an integer"))
      |> require_match("the error should show the string")
    }),

    it("find_step names a Then step in the undefined step error", fn() {
      // Act
      let actual_value = find_step(new(initial: Nil), ThenPhase, "x")

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("Undefined step: Then x"))
      |> require_match("the error should name the Then phase")
    }),

    it("find_step names a When step in the undefined step error", fn() {
      // Act
      let actual_value = find_step(new(initial: Nil), WhenPhase, "x")

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("Undefined step: When x"))
      |> require_match("the error should name the When phase")
    }),

    it("find_step does not match a definition of another phase", fn() {
      // Act
      let actual_value =
        new(initial: Nil)
        |> given("a b", steps_test_action)
        |> find_step(ThenPhase, "a b")
        |> result.map(capture_count_of)

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("Undefined step: Then a b"))
      |> require_match("a Given definition should not match a Then step")
    }),

    it("find_step returns the duplicate step definition error", fn() {
      // Act
      let actual_value =
        new(initial: Nil)
        |> given("a b", steps_test_action)
        |> given("a b", steps_test_action)
        |> find_step(GivenPhase, "a b")
        |> result.map(capture_count_of)

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error(
        "Duplicate step definition: Given \"a b\" is already defined. Each pattern can have one definition for each of Given, When and Then.",
      ))
      |> require_match("a duplicate should make find_step fail")
    }),

    it("find_step gives a Given definition as an action", fn() {
      // Act
      let actual_value =
        new(initial: Nil)
        |> given("a b", steps_test_action)
        |> find_step(GivenPhase, "a b")
        |> result.map(definition_kind)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok("action"))
      |> require_match("a Given definition should be an action")
    }),

    it("find_step gives a When definition as an action", fn() {
      // Act
      let actual_value =
        new(initial: Nil)
        |> when("a b", steps_test_action)
        |> find_step(WhenPhase, "a b")
        |> result.map(definition_kind)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok("action"))
      |> require_match("a When definition should be an action")
    }),

    it("find_step gives a Then definition as a check", fn() {
      // Act
      let actual_value =
        new(initial: Nil)
        |> then("a b", steps_test_check)
        |> find_step(ThenPhase, "a b")
        |> result.map(definition_kind)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok("check"))
      |> require_match("a Then definition should be a check")
    }),

    it("validate returns Ok for a registry without duplicates", fn() {
      // Act
      let actual_value =
        new(initial: Nil)
        |> given("a b", steps_test_action)
        |> when("a b", steps_test_action)
        |> then("a b", steps_test_check)
        |> validate

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(Nil))
      |> require_match("one pattern in three phases is not a duplicate")
    }),

    it("validate gives one line for each duplicate in registration order", fn() {
      // Act
      let actual_value =
        new(initial: Nil)
        |> given("a b", steps_test_action)
        |> given("a b", steps_test_action)
        |> then("c", steps_test_check)
        |> then("c", steps_test_check)
        |> validate

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error(
        "Duplicate step definition: Given \"a b\" is already defined. Each pattern can have one definition for each of Given, When and Then.\nDuplicate step definition: Then \"c\" is already defined. Each pattern can have one definition for each of Given, When and Then.",
      ))
      |> require_match("each duplicate should have its own line")
    }),

    it("get_int returns Error for a capture that is not an int", fn() {
      // Act
      let actual_value = get_int([CapturedWord("a")], 0)

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("Capture 0 is the word \"a\", not an integer"))
      |> require_match("a word is not an int")
    }),

    it("get_float extracts a captured float", fn() {
      // Act
      let actual_value = get_float([CapturedFloat(1.5)], 0)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok(1.5))
      |> require_match("the float should come back")
    }),

    it("get_float returns Error for a capture that is not a float", fn() {
      // Act
      let actual_value = get_float([CapturedInt(1)], 0)

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("Capture 0 is the integer 1, not a float"))
      |> require_match("an int is not a float")
    }),

    it("get_float returns Error when capture index is out of bounds", fn() {
      // Act
      let actual_value = get_float([], 0)

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("No capture at index 0: the step has no captures"))
      |> require_match("an empty list has no capture")
    }),

    it("get_string accepts a captured word", fn() {
      // Act
      let actual_value = get_string([CapturedWord("w")], 0)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok("w"))
      |> require_match("a word should count as a string")
    }),

    it("get_string returns Error for a capture that is not a string", fn() {
      // Act
      let actual_value = get_string([CapturedInt(1)], 0)

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("Capture 0 is the integer 1, not a string"))
      |> require_match("an int is not a string")
    }),

    it("get_string returns Error when capture index is out of bounds", fn() {
      // Act
      let actual_value = get_string([], 0)

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("No capture at index 0: the step has no captures"))
      |> require_match("an empty list has no capture")
    }),

    it("get_word accepts a captured string", fn() {
      // Act
      let actual_value = get_word([CapturedString("s")], 0)

      // Assert
      actual_value
      |> should
      |> match_equal(Ok("s"))
      |> require_match("a string should count as a word")
    }),

    it("get_word returns Error for a capture that is not a word", fn() {
      // Act
      let actual_value = get_word([CapturedInt(1)], 0)

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("Capture 0 is the integer 1, not a word"))
      |> require_match("an int is not a word")
    }),

    it("get_word returns Error when capture index is out of bounds", fn() {
      // Act
      let actual_value = get_word([], 0)

      // Assert
      actual_value
      |> result.map_error(format_step_error)
      |> should
      |> match_equal(Error("No capture at index 0: the step has no captures"))
      |> require_match("an empty list has no capture")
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
  count_captures(matched.captures)
}

fn assert_capture_count(result) {
  case result {
    Ok(StepMatch(_handler, captures)) ->
      count_captures(captures)
      |> should
      |> match_equal(2)
      |> require_match("should have 2 captures")
    Error(message) -> Ok(build_failure(format_step_error(message)))
  }
}

fn assert_captured_integer(result) {
  case result {
    Ok(StepMatch(_handler, captures)) ->
      get_int(captures, 0)
      |> should
      |> match_equal(Ok(3))
      |> require_match("first capture should be int 3")
    Error(message) -> Ok(build_failure(format_step_error(message)))
  }
}

fn assert_captured_word(result) {
  case result {
    Ok(StepMatch(_handler, captures)) ->
      get_word(captures, 1)
      |> should
      |> match_equal(Ok("apples"))
      |> require_match("second capture should be word apples")
    Error(message) -> Ok(build_failure(format_step_error(message)))
  }
}

fn assert_captured_string(result) {
  case result {
    Ok(StepMatch(_handler, captures)) ->
      get_string(captures, 0)
      |> should
      |> match_equal(Ok("hello"))
      |> require_match("string capture should be unquoted")
    Error(message) -> Ok(build_failure(format_step_error(message)))
  }
}
