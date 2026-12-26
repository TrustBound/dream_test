%% A separate mailbox for each frozen clock. The creator's monitor also
%% covers normal test exits, which a link alone would miss.
-module(dream_test_clock_ffi).
-export([start/2, init/3, now/1, pending/1, advance/2, cancel/2, schedule/4,
         start_real/3]).

-record(state, {owner, now, observer, sequence = 0, queue}).

start(Now, Observer) ->
    spawn(?MODULE, init, [self(), Now, Observer]).

init(Owner, Now, Observer) ->
    loop(#state{owner = monitor(process, Owner), now = Now,
                observer = Observer, queue = gb_trees:empty()}).

now(Pid) -> gen_server:call(Pid, now, infinity).
pending(Pid) -> gen_server:call(Pid, pending, infinity).
advance(Pid, Step) -> gen_server:call(Pid, {advance, Step}, infinity).
cancel(Pid, Key) -> gen_server:call(Pid, {cancel, Key}, infinity).
schedule(Pid, Delay, Subject, Message) ->
    gen_server:call(Pid, {schedule, Delay, Subject, Message}, infinity).

%% Delegate subject tagging and named destinations to gleam_erlang.
start_real(Delay, Subject, Message) ->
    try 'gleam@erlang@process':send_after(Subject, Delay, Message) of
        Reference -> {ok, {native, Reference}}
    catch error:badarg -> {error, Delay}
    end.

loop(#state{owner = Monitor} = State) ->
    receive
        {'DOWN', Monitor, process, _, _} -> ok;
        {'$gen_call', From, Request} ->
            {Reply, Next} = handle(Request, From, State),
            gen_server:reply(From, Reply),
            loop(Next)
    end.

handle(now, _, State) -> {State#state.now, State};
handle(pending, _, #state{queue = Queue} = State) ->
    {[Entry || {_, {Entry, _, _}} <- gb_trees:to_list(Queue)], State};
handle({schedule, Delay, Subject, Message}, {Caller, _}, State) ->
    End = erlang:convert_time_unit(erlang:system_info(end_time), native, millisecond),
    case Delay >= 0 andalso Delay =< End - erlang:monotonic_time(millisecond) of
        true -> register_timer(Delay, Caller, Subject, Message, State);
        false -> {{error, Delay}, State}
    end;
handle({cancel, Key}, _, #state{queue = Queue} = State) ->
    case gb_trees:is_defined(Key, Queue) of
        true -> {true, State#state{queue = gb_trees:delete(Key, Queue)}};
        false -> {false, State}
    end;
handle({advance, Step}, _, #state{now = Now, queue = Queue} = State) ->
    Target = Now + Step,
    {Target, State#state{now = Target, queue = expire(Target, Queue)}}.

%% The sequence makes deadline ties stable even when callers race.
register_timer(Delay, Caller, Subject, Message,
               #state{now = Now, sequence = Sequence, queue = Queue} = State) ->
    Deadline = Now + Delay,
    Key = {Deadline, Sequence},
    Timer = {simulated, self(), Key},
    Entry = {registration, Timer, Caller, Delay, Deadline},
    Next = gb_trees:insert(Key, {Entry, Subject, Message}, Queue),
    notify(State#state.observer, Entry),
    {{ok, Timer}, State#state{queue = Next, sequence = Sequence + 1}}.

notify(none, _) -> ok;
notify({some, Observer}, Entry) -> deliver(Observer, Entry).

expire(Target, Queue) ->
    case gb_trees:is_empty(Queue) of
        true -> Queue;
        false -> expire_first(Target, Queue, gb_trees:smallest(Queue))
    end.

expire_first(Target, Queue, {{Deadline, _} = Key, {_, Subject, Message}})
  when Deadline =< Target ->
    deliver(Subject, Message),
    expire(Target, gb_trees:delete(Key, Queue));
expire_first(_, Queue, _) -> Queue.

%% As with send_after, a missing registered name at expiry drops only
%% that delivery. A later timer may still have a live recipient.
deliver(Subject, Message) ->
    try 'gleam@erlang@process':send(Subject, Message)
    catch error:#{gleam_error := let_assert, function := <<"send">>} -> ok
    end.
