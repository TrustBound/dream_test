import dream_errors.{Invalid}
import dream_test/clock.{
  type Clock, type Timer, Registration, Request, add_time, create_real,
  get_clock, get_next_timer, get_time, get_timers, start_frozen,
  start_test_clock, start_timer, stop_timer,
}
import dream_test/matchers.{match_equal, match_in_range, require_match, should}
import dream_test/timing.{now_ms}
import dream_test/unit.{describe, it}
import gleam/erlang/process.{
  type Pid, type Subject, named_subject, new_name, new_subject, receive,
  receive_forever, self, send, spawn, spawn_unlinked,
}
import gleam/list.{length}
import gleam/option.{None, Some}

pub fn tests() {
  describe("dream_test/clock", [
    it("keeps the registration when a waiting reader exits", fn() {
      // Arrange
      let time = start_test_clock(at_ms: 0)
      let worker = self()
      let reader = spawn_unlinked(fn() { get_next_timer(time, worker) })
      stop_waiting_reader(reader)
      let assert Ok(timer) = schedule(get_clock(time), new_subject())

      // Act
      let registration = get_next_timer(time, worker)

      // Assert
      registration.timer
      |> should
      |> match_equal(timer)
      |> require_match("expected the unread registration after reader exit")
    }),

    it("starts a test clock at the requested reading", fn() {
      // Arrange
      let time = start_test_clock(at_ms: -42)

      // Act
      let reading = get_time(get_clock(time))

      // Assert
      reading
      |> should
      |> match_equal(-42)
      |> require_match("expected the chosen starting instant")
    }),

    it("reports the retry scheduled after the first timer fires", fn() {
      // Arrange
      let time = start_test_clock(at_ms: 100)
      let source = get_clock(time)
      let worker = spawn(fn() { run_retries(source) })
      let first = get_next_timer(time, worker)
      let assert Ok(_) = add_time(time, first.delay_ms)

      // Act
      let retry = get_next_timer(time, worker)

      // Assert
      retry.deadline_ms
      |> should
      |> match_equal(115)
      |> require_match("expected the second deadline after both delays")
    }),

    it(
      "reads earlier registrations in scheduling order even after cancellation and expiry",
      fn() {
        // Arrange
        let time = start_test_clock(at_ms: 0)
        let source = get_clock(time)
        let inbox = new_subject()
        let assert Ok(later) = start_timer(source, Request(inbox, 20, Nil))
        let assert Ok(sooner) = start_timer(source, Request(inbox, 10, Nil))
        let assert True = stop_timer(later)
        let assert Ok(_) = add_time(time, 10)

        // Act
        let registrations = #(
          get_next_timer(time, self()),
          get_next_timer(time, self()),
        )

        // Assert
        registrations
        |> should
        |> match_equal(#(
          Registration(later, self(), 20, 20),
          Registration(sooner, self(), 10, 10),
        ))
        |> require_match("expected each registration once in scheduling order")
      },
    ),

    it(
      "preserves another worker's earlier registration on the same clock",
      fn() {
        // Arrange
        let time = start_test_clock(at_ms: 0)
        let source = get_clock(time)
        let inbox = new_subject()
        let assert Ok(earlier) = schedule(source, inbox)
        let worker = spawn(fn() { schedule(source, inbox) })

        // Act
        let registrations = #(
          get_next_timer(time, worker).caller,
          get_next_timer(time, self()).timer,
        )

        // Assert
        registrations
        |> should
        |> match_equal(#(worker, earlier))
        |> require_match(
          "expected the scheduling worker to identify each event",
        )
      },
    ),

    it("keeps one worker's registrations separate across test clocks", fn() {
      // Arrange
      let first = start_test_clock(at_ms: 0)
      let second = start_test_clock(at_ms: 0)
      let inbox = new_subject()
      let assert Ok(left) = schedule(get_clock(first), inbox)
      let assert Ok(right) = schedule(get_clock(second), inbox)

      // Act
      let timers = #(
        get_next_timer(second, self()).timer,
        get_next_timer(first, self()).timer,
      )

      // Assert
      timers
      |> should
      |> match_equal(#(right, left))
      |> require_match("expected timer identities from the selected clocks")
    }),

    it("reading a registration leaves the timer outstanding", fn() {
      // Arrange
      let time = start_test_clock(at_ms: 0)
      let assert Ok(_) = schedule(get_clock(time), new_subject())
      let registration = get_next_timer(time, self())

      // Act
      let pending = get_timers(time)

      // Assert
      pending
      |> should
      |> match_equal([registration])
      |> require_match("expected the timer to remain scheduled")
    }),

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

fn run_retries(source: Clock) {
  let inbox = new_subject()
  let assert Ok(_) = start_timer(source, Request(inbox, 5, Nil))
  receive_forever(inbox)
  let assert Ok(_) = start_timer(source, Request(inbox, 10, Nil))
  Nil
}

@external(erlang, "dream_test_clock_test_ffi", "stop_waiting_reader")
fn stop_waiting_reader(reader: Pid) -> Nil
