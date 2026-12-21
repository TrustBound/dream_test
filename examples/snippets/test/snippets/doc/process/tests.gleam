import dream_test/matchers.{match_equal, require_match, should}
import dream_test/types.{AssertionOk}
import dream_test/unit.{describe, it}
import snippets/doc/process/await_ready.{ready_when_check_is_true}
import snippets/doc/process/await_some.{ready_with_the_ok_value}
import snippets/doc/process/counter_message.{messages_set_the_count}
import snippets/doc/process/default_poll_config.{default_waits_five_seconds}
import snippets/doc/process/get_count.{one_increment_counts_one}
import snippets/doc/process/port_selection.{port_holds_its_number}
import snippets/doc/process/quick_poll_config.{quick_waits_one_second}
import snippets/doc/process/set_count.{set_count_sets_forty_two}
import snippets/doc/process/start_actor.{todos_keep_insertion_order}
import snippets/doc/process/start_counter.{two_increments_count_two}
import snippets/doc/process/start_counter_with.{decrement_from_ten_gives_nine}
import snippets/doc/process/unique_port.{unique_port_is_in_the_safe_range}

pub fn tests() {
  describe("Doc examples: process", [
    it("two_increments_count_two passes", fn() {
      // Act
      let result = two_increments_count_two()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected two_increments_count_two to pass")
    }),
    it("messages_set_the_count passes", fn() {
      // Act
      let result = messages_set_the_count()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected messages_set_the_count to pass")
    }),
    it("decrement_from_ten_gives_nine passes", fn() {
      // Act
      let result = decrement_from_ten_gives_nine()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected decrement_from_ten_gives_nine to pass")
    }),
    it("one_increment_counts_one passes", fn() {
      // Act
      let result = one_increment_counts_one()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected one_increment_counts_one to pass")
    }),
    it("set_count_sets_forty_two passes", fn() {
      // Act
      let result = set_count_sets_forty_two()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected set_count_sets_forty_two to pass")
    }),
    it("port_holds_its_number passes", fn() {
      // Act
      let result = port_holds_its_number()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected port_holds_its_number to pass")
    }),
    it("unique_port_is_in_the_safe_range passes", fn() {
      // Act
      let result = unique_port_is_in_the_safe_range()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected unique_port_is_in_the_safe_range to pass")
    }),
    it("todos_keep_insertion_order passes", fn() {
      // Act
      let result = todos_keep_insertion_order()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected todos_keep_insertion_order to pass")
    }),
    it("default_waits_five_seconds passes", fn() {
      // Act
      let result = default_waits_five_seconds()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected default_waits_five_seconds to pass")
    }),
    it("quick_waits_one_second passes", fn() {
      // Act
      let result = quick_waits_one_second()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected quick_waits_one_second to pass")
    }),
    it("ready_when_check_is_true passes", fn() {
      // Act
      let result = ready_when_check_is_true()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected ready_when_check_is_true to pass")
    }),
    it("ready_with_the_ok_value passes", fn() {
      // Act
      let result = ready_with_the_ok_value()

      // Assert
      result
      |> should
      |> match_equal(Ok(AssertionOk))
      |> require_match("expected ready_with_the_ok_value to pass")
    }),
  ])
}
