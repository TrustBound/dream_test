import dream_errors.{Invalid}
import dream_test/clock.{
  type Clock, type Timer, Registration, Request, add_time, create_real,
  get_clock, get_time, get_timers, start_frozen, start_timer, stop_timer,
}
import dream_test/matchers.{match_equal, match_in_range, require_match, should}
import dream_test/timing.{now_ms}
import dream_test/unit.{describe, it}
import gleam/erlang/process.{
  type Subject, named_subject, new_name, new_subject, receive, receive_forever,
  self, send, spawn,
}
import gleam/list.{length}
import gleam/option.{None, Some}

pub fn tests() {
  describe("dream_test/clock", [
    it("keeps the supplied reading until a step", fn() {
      // Arrange
      let frozen = start_frozen(-9, None)
      let source = get_clock(frozen)
      // Act
      let observed = #(get_time(source), get_time(source))
      // Assert
      observed
      |> should
      |> match_equal(#(-9, -9))
      |> require_match(
        "expected the clock to keep the supplied reading until a step",
      )
    }),
    it("reads the same monotonic timeline as Erlang", fn() {
      // Arrange
      let source = create_real()
      let before = now_ms()
      // Act
      let observed = get_time(source)
      // Assert
      observed
      |> should
      |> match_in_range(before, now_ms())
      |> require_match(
        "expected the clock to read the same monotonic timeline as Erlang",
      )
    }),
    it("keeps two workers on independent clocks", fn() {
      // Arrange
      let first = start_frozen(0, None)
      let second = start_frozen(100, None)
      let inbox = new_subject()
      let ready = new_subject()
      let _first_worker =
        spawn(fn() {
          send(ready, start_timer(get_clock(first), Request(inbox, 5, "first")))
        })
      let _second_worker =
        spawn(fn() {
          send(
            ready,
            start_timer(get_clock(second), Request(inbox, 5, "second")),
          )
        })
      let assert Ok(_) = receive_forever(ready)
      let assert Ok(_) = receive_forever(ready)
      let assert Ok(_) = add_time(second, 5)
      // Act
      let observed = #(
        get_time(get_clock(first)),
        length(get_timers(first)),
        receive(inbox, 0),
        receive(inbox, 0),
      )
      // Assert
      observed
      |> should
      |> match_equal(#(0, 1, Ok("second"), Error(Nil)))
      |> require_match(
        "expected the clock to keep two workers on independent clocks",
      )
    }),
    it("identifies the worker before advancing", fn() {
      // Arrange
      let events = new_subject()
      let inbox = new_subject()
      let frozen = start_frozen(20, Some(events))
      let source = get_clock(frozen)
      let worker = spawn(fn() { schedule(source, inbox) })
      let registration = receive_forever(events)
      let assert Ok(_) = add_time(frozen, 5)
      // Act
      let observed = #(
        registration.caller,
        registration.delay_ms,
        registration.deadline_ms,
        receive(inbox, 0),
      )
      // Assert
      observed
      |> should
      |> match_equal(#(worker, 5, 25, Ok("ready")))
      |> require_match(
        "expected the clock to identify the worker before advancing",
      )
    }),
    it("retains the original delay after a partial step", fn() {
      // Arrange
      let frozen = start_frozen(10, None)
      let assert Ok(timer) = schedule(get_clock(frozen), new_subject())
      let assert Ok(_) = add_time(frozen, 4)
      // Act
      let observed = get_timers(frozen)
      // Assert
      observed
      |> should
      |> match_equal([Registration(timer, self(), 5, 15)])
      |> require_match(
        "expected the clock to retain the original delay after a partial step",
      )
    }),
    it("records a registration even if already cancelled", fn() {
      // Arrange
      let events = new_subject()
      let frozen = start_frozen(30, Some(events))
      let assert Ok(timer) = schedule(get_clock(frozen), new_subject())
      let assert True = stop_timer(timer)
      // Act
      let observed = #(receive(events, 0), get_timers(frozen))
      // Assert
      observed
      |> should
      |> match_equal(#(Ok(Registration(timer, self(), 5, 35)), []))
      |> require_match(
        "expected the clock to record a registration even if already cancelled",
      )
    }),
    it("cancels exactly once without delivering", fn() {
      // Arrange
      let frozen = start_frozen(0, None)
      let inbox = new_subject()
      let assert Ok(timer) = schedule(get_clock(frozen), inbox)
      let first = stop_timer(timer)
      let assert Ok(_) = add_time(frozen, 5)
      // Act
      let observed = #(first, stop_timer(timer), receive(inbox, 0))
      // Assert
      observed
      |> should
      |> match_equal(#(True, False, Error(Nil)))
      |> require_match(
        "expected the clock to cancel exactly once without delivering",
      )
    }),
    it("releases zero delay only on an explicit step", fn() {
      // Arrange
      let frozen = start_frozen(42, None)
      let inbox = new_subject()
      let assert Ok(timer) =
        start_timer(get_clock(frozen), Request(inbox, 0, True))
      let before = receive(inbox, 0)
      let step = add_time(frozen, 0)
      // Act
      let observed = #(before, step, receive(inbox, 0), stop_timer(timer))
      // Assert
      observed
      |> should
      |> match_equal(#(Error(Nil), Ok(42), Ok(True), False))
      |> require_match(
        "expected the clock to release zero delay only on an explicit step",
      )
    }),
    it("sends once in deadline order and registration order", fn() {
      // Arrange
      let frozen = start_frozen(0, None)
      let source = get_clock(frozen)
      let inbox = new_subject()
      let assert Ok(_) = start_timer(source, Request(inbox, 9, "last"))
      let assert Ok(_) = start_timer(source, Request(inbox, 4, "first"))
      let assert Ok(_) = start_timer(source, Request(inbox, 4, "second"))
      let assert Ok(_) = add_time(frozen, 3)
      let before = receive(inbox, 0)
      let assert Ok(_) = add_time(frozen, 6)
      let assert Ok(_) = add_time(frozen, 1)
      // Act
      let observed = #(
        before,
        receive(inbox, 0),
        receive(inbox, 0),
        receive(inbox, 0),
        receive(inbox, 0),
        get_timers(frozen),
      )
      // Assert
      observed
      |> should
      |> match_equal(
        #(Error(Nil), Ok("first"), Ok("second"), Ok("last"), Error(Nil), []),
      )
      |> require_match(
        "expected the clock to send once in deadline order and registration order",
      )
    }),
    it("rejects a backward step without changing time", fn() {
      // Arrange
      let frozen = start_frozen(18, None)
      // Act
      let observed = #(add_time(frozen, -1), get_time(get_clock(frozen)))
      // Assert
      observed
      |> should
      |> match_equal(#(
        Error(Invalid("Cannot move a frozen clock backwards", -1)),
        18,
      ))
      |> require_match(
        "expected the clock to reject a backward step without changing time",
      )
    }),
    it("rejects negative delays on both clocks", fn() {
      // Arrange
      let frozen = start_frozen(0, None)
      let request = Request(new_subject(), -1, Nil)
      let expected =
        Error(Invalid(
          "Delay is outside the Erlang timer range in milliseconds",
          -1,
        ))
      // Act
      let observed = #(
        start_timer(create_real(), request),
        start_timer(get_clock(frozen), request),
        get_timers(frozen),
      )
      // Assert
      observed
      |> should
      |> match_equal(#(expected, expected, []))
      |> require_match(
        "expected the clock to reject negative delays on both clocks",
      )
    }),
    it("rejects delays beyond the VM range on both clocks", fn() {
      // Arrange
      let frozen = start_frozen(0, None)
      let delay = 1_000_000_000_000_000_000_000
      let request = Request(new_subject(), delay, Nil)
      let expected =
        Error(Invalid(
          "Delay is outside the Erlang timer range in milliseconds",
          delay,
        ))
      // Act
      let observed = #(
        start_timer(create_real(), request),
        start_timer(get_clock(frozen), request),
      )
      // Assert
      observed
      |> should
      |> match_equal(#(expected, expected))
      |> require_match(
        "expected the clock to reject delays beyond the VM range on both clocks",
      )
    }),
    it("sends a real timer and cannot cancel after delivery", fn() {
      // Arrange
      let inbox = new_subject()
      let assert Ok(timer) = schedule(create_real(), inbox)
      let message = receive_forever(inbox)
      // Act
      let observed = #(message, stop_timer(timer))
      // Assert
      observed
      |> should
      |> match_equal(#("ready", False))
      |> require_match(
        "expected the clock to send a real timer and cannot cancel after delivery",
      )
    }),
    it("cancels a native timer before expiry", fn() {
      // Arrange
      let assert Ok(timer) =
        start_timer(create_real(), Request(new_subject(), 60_000, Nil))
      // Act
      let observed = #(stop_timer(timer), stop_timer(timer))
      // Assert
      observed
      |> should
      |> match_equal(#(True, False))
      |> require_match(
        "expected the clock to cancel a native timer before expiry",
      )
    }),
    it("keeps delivering when a name has no owner", fn() {
      // Arrange
      let frozen = start_frozen(0, None)
      let source = get_clock(frozen)
      let missing = named_subject(new_name("absent"))
      let inbox = new_subject()
      let assert Ok(_) = schedule(source, missing)
      let assert Ok(_) = schedule(source, inbox)
      let assert Ok(_) = add_time(frozen, 5)
      // Act
      let observed = receive(inbox, 0)
      // Assert
      observed
      |> should
      |> match_equal(Ok("ready"))
      |> require_match(
        "expected the clock to keep delivering when a name has no owner",
      )
    }),
  ])
}

fn schedule(
  source: Clock,
  inbox: Subject(String),
) -> Result(Timer, dream_errors.Error(Int)) {
  start_timer(source, Request(inbox, 5, "ready"))
}
