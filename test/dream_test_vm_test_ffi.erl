-module(dream_test_vm_test_ffi).
-export([
    cli_source/1,
    call_fixture/1,
    print_arguments/1,
    print_environment/1,
    print_directory/1,
    current_directory/0,
    print_input/1,
    halt_here/1,
    suspend_watcher_and_wait/1,
    run_without_coverage/3,
    run_on_windows/3,
    ask_closed_port_to_stop/0,
    send_child_counts/4
]).

%% Helpers for test/dream_test/vm_test.gleam. The functions that end in
%% `/1` and print or halt are `main` functions that run in the new BEAM.

%% Send the counts of `Times` new BEAMs for the module named `ModuleName`,
%% which a measurement claims, as `dream_test_vm_ffi:run/3` does when a new BEAM ends: a count
%% of 1 for each line from `First` to `Last`. Returns how many bytes the persistent terms
%% grew while the counts arrived.
send_child_counts(ModuleName, Times, First, Last) ->
    Module = binary_to_atom(ModuleName),
    {AllClaimed, _Copies} = dream_test_coverage_ffi:child_copies(),
    Claimed = [Claim || {ClaimedModule, _Measurement} = Claim <- AllClaimed, ClaimedModule =:= Module],
    Counts = [{Module, [{Line, 1} || Line <- lists:seq(First, Last)]} || Claimed =/= []],
    Before = maps:get(memory, persistent_term:info()),
    repeat_counts(Times, Claimed, Counts),
    maps:get(memory, persistent_term:info()) - Before.

%% The source of a fixture module named Module. Each function is on its own
%% line, so the tests can name the line of each halt.
cli_source(Module) ->
    unicode:characters_to_binary([
        "-module(", Module, ").\n",
        "-export([halt_with/1, halt_default/0, halt_with_options/1, halt_by_reference/1, wait/0]).\n",
        "halt_with(Code) -> erlang:halt(Code).\n",
        "halt_default() -> erlang:halt().\n",
        "halt_with_options(Code) -> erlang:halt(Code, [{flush, true}]).\n",
        "halt_by_reference(Code) -> Halt = fun erlang:halt/1, Halt(Code).\n",
        "wait() -> receive after infinity -> ok end.\n"
    ]).

%% Call `Module:Function(Arguments...)`.
call_fixture({Module, Function, Arguments}) ->
    apply(binary_to_atom(Module), binary_to_atom(Function), Arguments).

print_arguments(_Input) ->
    io:format("~tp~n", [init:get_plain_arguments()]).

print_environment(Name) ->
    io:format("~ts~n", [os:getenv(unicode:characters_to_list(Name))]).

print_directory(_Input) ->
    {ok, Directory} = file:get_cwd(),
    io:format("~ts~n", [Directory]).

%% The directory of the test BEAM, as a binary.
current_directory() ->
    {ok, Directory} = file:get_cwd(),
    unicode:characters_to_binary(Directory).

print_input(Input) ->
    io:format("~tp~n", [Input]).

%% A halt in a module that coverage does not measure.
halt_here(Code) ->
    erlang:halt(Code).

%% Stop the process that reads stdin, so a stop request gets no answer.
%% Then print a line every 100 ms, so output arrives after the stop request
%% too.
suspend_watcher_and_wait(_Input) ->
    true = erlang:suspend_process(whereis(dream_test_vm_watcher)),
    print_forever().

print_forever() ->
    io:format("waiting~n"),
    timer:sleep(100),
    print_forever().

run_without_coverage(Config, Main, Input) ->
    dream_test_vm_ffi:run_with(os:type(), {[], []}, Config, Main, Input).

run_on_windows(Config, Main, Input) ->
    dream_test_vm_ffi:run_with({win32, nt}, {[], []}, Config, Main, Input).

ask_closed_port_to_stop() ->
    Port = open_port({spawn_executable, "/bin/sh"}, [{args, ["-c", "exit 0"]}]),
    true = port_close(Port),
    ok = dream_test_vm_ffi:ask_to_stop(Port),
    nil.

repeat_counts(0, _Claimed, _Counts) -> ok;
repeat_counts(Times, Claimed, Counts) ->
    ok = dream_test_coverage_ffi:add_child_counts(Claimed, Counts),
    repeat_counts(Times - 1, Claimed, Counts).
