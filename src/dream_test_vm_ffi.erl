-module(dream_test_vm_ffi).
-export([run/3, run_with/5, ask_to_stop/1, boot/1, halt/0, halt/1, halt/2, watch_stdin/0]).
%% `halt/0,1,2` here are this module's own. Calls to the BIF say `erlang:`.
-compile({no_auto_import, [halt/0, halt/1, halt/2]}).

%% Erlang side of `dream_test/vm`.
%%
%% `run/3` runs `Module:Function(Input)` in a new `erl` OS process: a new
%% BEAM. It returns a Gleam `Result`. Its tuples must match the
%% constructors of `dream_test/vm.VmOutcome`, `Ending` and `VmError`
%% exactly.
%%
%% When a coverage run is active, the new BEAM loads a child copy of each
%% measured module (see `dream_test_coverage_ffi:child_copies/0`). In a
%% child copy, every direct call to `erlang:halt` is a call to `halt/0,1,2`
%% of this module, which writes the line counts to the report file and then
%% calls `erlang:halt` with the same arguments. The new BEAM also writes the
%% report when `main` returns, when it raises, and when the parent asks it
%% to stop. The parent then adds the counts to the measurement
%% (`dream_test_coverage_ffi:add_child_counts/2`).

%% The persistent term of the new BEAM that holds the report path and the
%% measured modules.
-define(REPORT, {?MODULE, report}).
%% How long the new BEAM has to write its report and halt after a stop
%% request, before the parent kills it.
-define(STOP_GRACE_MS, 2000).
%% The exit status of a new BEAM that stops on a stop request.
-define(STOP_STATUS, 124).
%% The shell command that runs `erl` with its standard error in a file.
%% `exec` keeps the OS process, so the port's OS pid is the BEAM's.
-define(SHELL_COMMAND, "exec \"$0\" \"$@\" 2>\"$DREAM_TEST_VM_STDERR\"").

%% ---------------------------------------------------------------------------
%% In the test run
%% ---------------------------------------------------------------------------

run(Config, Main, Input) ->
    run_with(os:type(), dream_test_coverage_ffi:child_copies(), Config, Main, Input).

%% `run/3` for the facts it reads: the OS type and the child copies. The
%% tests call it with other facts.
run_with({unix, _}, ChildCopies, Config, Main, Input) ->
    case main_function(Main) of
        {ok, MainFunction} -> run_portable(unportable(Input, []), ChildCopies, Config, MainFunction, Input);
        {error, _} = Error -> Error
    end;
run_with({Family, Name}, _ChildCopies, _Config, _Main, _Input) ->
    {error, {unsupported_platform, format_reason({Family, Name})}}.

%% The module and name of a named function. An anonymous function has a
%% generated name that starts with `-`, or it holds the values it captured.
main_function(Main) ->
    {module, Module} = erlang:fun_info(Main, module),
    {name, Name} = erlang:fun_info(Main, name),
    {env, Captured} = erlang:fun_info(Main, env),
    named_function(Module, Name, Captured =:= [] andalso hd(atom_to_list(Name)) =/= $-).

named_function(Module, Name, true) ->
    {module, Module} = code:ensure_loaded(Module),
    exported_function(Module, Name, erlang:function_exported(Module, Name, 1));
named_function(_Module, Name, false) ->
    {error, {not_a_named_function, atom_to_binary(Name)}}.

exported_function(Module, Name, true) ->
    {ok, {Module, Name}};
exported_function(Module, Name, false) ->
    {error, {not_public, atom_to_binary(Module), atom_to_binary(Name)}}.

%% The values in Term that do not exist in another BEAM.
unportable(Term, Found) when is_pid(Term); is_port(Term); is_reference(Term); is_function(Term) ->
    [Term | Found];
unportable(Term, Found) when is_tuple(Term) ->
    unportable(tuple_to_list(Term), Found);
unportable(Term, Found) when is_map(Term) ->
    unportable(maps:to_list(Term), Found);
unportable([Head | Tail], Found) ->
    unportable(Tail, unportable(Head, Found));
unportable(_Term, Found) ->
    Found.

run_portable([], {Claimed, Copies}, Config, MainFunction, Input) ->
    Folder = run_folder(),
    Run = start(Folder, Copies, Config, MainFunction, Input),
    Ended = collect(Run, []),
    {ok, Stderr} = file:read_file(filename:join(Folder, "stderr.txt")),
    Report = read_report(file:read_file(filename:join(Folder, "report.bin"))),
    ok = add_counts(Claimed, Report),
    ok = file:del_dir_r(Folder),
    outcome(Ended, Report, Claimed, Stderr, Config);
run_portable([Unportable | _], _ChildCopies, _Config, _MainFunction, _Input) ->
    {error, {input_not_portable, format_reason(Unportable)}}.

%% A new folder for the files of one run, under the working directory.
run_folder() ->
    Unique = integer_to_list(erlang:unique_integer([positive])),
    Folder = filename:absname(filename:join(["build", "dream_test", "vm", os:getpid() ++ "-" ++ Unique])),
    ok = filelib:ensure_path(Folder),
    Folder.

start(Folder, Copies, {vm_config, Arguments, Environment, Directory, TimeoutMs}, {Module, Function}, Input) ->
    RequestPath = filename:join(Folder, "request.bin"),
    Request = #{
        modules => Copies,
        main => {Module, Function},
        input => Input,
        report => filename:join(Folder, "report.bin"),
        applications => [Application || {ok, Application} <- [application:get_application(Module)]]
    },
    ok = file:write_file(RequestPath, term_to_binary(Request)),
    Erl = filename:join([code:root_dir(), "bin", "erl"]),
    Port = open_port({spawn_executable, "/bin/sh"}, [
        exit_status, binary, use_stdio,
        {env, [{"DREAM_TEST_VM_STDERR", filename:join(Folder, "stderr.txt")} | environment(Environment)]},
        {args, ["-c", ?SHELL_COMMAND, Erl, "-noshell" | code_path_args()] ++
            ["-eval", boot_expression(RequestPath), "-extra" | [unicode:characters_to_list(Argument) || Argument <- Arguments]]}
        | directory(Directory)
    ]),
    {os_pid, OsPid} = erlang:port_info(Port, os_pid),
    #{port => Port, os_pid => OsPid, deadline => erlang:monotonic_time(millisecond) + TimeoutMs}.

environment(Environment) ->
    [{unicode:characters_to_list(Name), unicode:characters_to_list(Value)} || {Name, Value} <- Environment].

directory({some, Directory}) -> [{cd, unicode:characters_to_list(Directory)}];
directory(none) -> [].

%% The code path of the test run, without the directories of Erlang/OTP,
%% which the new BEAM has already.
code_path_args() ->
    Root = code:root_dir(),
    lists:append([["-pa", Path] || Path <- [filename:absname(Path) || Path <- code:get_path()], not lists:prefix(Root, Path)]).

%% The expression that the new BEAM evaluates first. It loads every child
%% copy before any module of dream_test runs, so this module's own lines
%% are counted from the start.
boot_expression(RequestPath) ->
    lists:flatten(io_lib:format(
        "{ok, Request} = file:read_file(~0p), "
        "#{modules := Copies} = Boot = binary_to_term(Request), "
        "[{module, Module} = code:load_binary(Module, File, Binary) || {Module, File, Binary} <- Copies], "
        "dream_test_vm_ffi:boot(Boot).",
        [RequestPath]
    )).

%% Read stdout until the new BEAM ends. At the deadline, ask it to stop.
collect(#{port := Port, deadline := Deadline} = Run, Chunks) ->
    receive
        {Port, {data, Data}} -> collect(Run, [Chunks, Data]);
        {Port, {exit_status, Status}} -> {finished, Status, iolist_to_binary(Chunks)}
    after remaining_ms(Deadline) ->
        ask_to_stop(Port),
        stop(Run#{deadline := erlang:monotonic_time(millisecond) + ?STOP_GRACE_MS}, Chunks)
    end.

remaining_ms(Deadline) ->
    max(0, Deadline - erlang:monotonic_time(millisecond)).

%% The port is closed when the new BEAM ended just now, and its exit
%% status is on its way. Exported for the tests, which cannot time that.
ask_to_stop(Port) ->
    try erlang:port_command(Port, <<"stop\n">>) of
        true -> ok
    catch
        error:badarg -> ok
    end.

%% Read stdout until the new BEAM ends after a stop request. Kill it when
%% it has not ended by the deadline, however much it still writes.
stop(#{port := Port, os_pid := OsPid, deadline := Deadline} = Run, Chunks) ->
    receive
        {Port, {data, Data}} -> stop(Run, [Chunks, Data]);
        {Port, {exit_status, _Status}} -> {timed_out, iolist_to_binary(Chunks)}
    after remaining_ms(Deadline) ->
        _ = os:cmd("kill -KILL " ++ integer_to_list(OsPid)),
        stop(Run#{deadline := erlang:monotonic_time(millisecond) + ?STOP_GRACE_MS}, Chunks)
    end.

read_report({ok, Binary}) -> binary_to_term(Binary);
read_report({error, enoent}) -> none.

add_counts(Claimed, {_Ending, Counts}) -> dream_test_coverage_ffi:add_child_counts(Claimed, Counts);
add_counts(_Claimed, none) -> ok.

outcome({timed_out, Stdout}, _Report, _Claimed, Stderr, {vm_config, _, _, _, TimeoutMs}) ->
    {error, {timed_out, TimeoutMs, Stdout, Stderr}};
outcome({finished, Status, Stdout}, {Ending, _Counts}, _Claimed, Stderr, _Config) ->
    {ok, {vm_outcome, Ending, Status, Stdout, Stderr}};
outcome({finished, Status, Stdout}, none, [], Stderr, _Config) ->
    {ok, {vm_outcome, halted, Status, Stdout, Stderr}};
outcome({finished, Status, Stdout}, none, _Claimed, Stderr, _Config) ->
    {error, {no_report, Status, Stdout, Stderr}}.

format_reason(Reason) ->
    unicode:characters_to_binary(io_lib:format("~tp", [Reason])).

%% ---------------------------------------------------------------------------
%% In the new BEAM
%% ---------------------------------------------------------------------------

%% Run `main` the way `gleam run` does: UTF-8 binary standard I/O and the
%% project's applications started. Write the report, then halt with 0 when
%% `main` returns, or with 1 when it raises.
boot(#{modules := Copies, main := {Module, Function}, input := Input, report := Report, applications := Applications}) ->
    persistent_term:put(?REPORT, {Report, [CopyModule || {CopyModule, _File, _Binary} <- Copies]}),
    ok = io:setopts(standard_io, [binary, {encoding, utf8}]),
    ok = io:setopts(standard_error, [{encoding, utf8}]),
    true = register(dream_test_vm_watcher, spawn(?MODULE, watch_stdin, [])),
    [{ok, _} = application:ensure_all_started(Application) || Application <- Applications],
    Ending = call_main(Module, Function, Input),
    report_then_halt(Ending, exit_status(Ending), []).

call_main(Module, Function, Input) ->
    try Module:Function(Input) of
        _Value -> returned
    catch
        Class:Reason:Stacktrace ->
            CallerFrames = lists:takewhile(fun is_caller_frame/1, Stacktrace),
            Text = unicode:characters_to_binary(erl_error:format_exception(Class, Reason, CallerFrames)),
            ok = io:put_chars(standard_error, [Text, $\n]),
            {crashed, Text}
    end.

%% The frames of the code that `main` called, without the frames of the
%% boot.
is_caller_frame({Module, _Function, _Arity, _Location}) -> Module =/= ?MODULE.

exit_status(returned) -> 0;
exit_status({crashed, _Text}) -> 1.

%% The parent writes a line to stdin to ask the new BEAM to stop, and stdin
%% ends when the parent is gone. Either way, write the report and halt.
watch_stdin() ->
    _ = io:get_line(standard_io, ""),
    report_then_halt(timed_out, ?STOP_STATUS, []).

%% The calls to `erlang:halt` in a child copy. This module's own calls are
%% not redirected.
halt() ->
    halt(0, []).

halt(Status) ->
    halt(Status, []).

halt(Status, Options) ->
    report_then_halt(halted, Status, Options).

%% Write `{Ending, Counts}` to the report file, then halt. A failed write
%% leaves no report, which the parent sees as a missing report.
%%
%% A line counter counts when its line starts, so a line that starts after
%% the counts are read is never counted. The read, the write and the halt
%% are therefore on one line, the last line that runs.
report_then_halt(Ending, Status, Options) ->
    {Report, Modules} = persistent_term:get(?REPORT),
    _ = file:write_file(Report, term_to_binary({Ending, [{Module, code:get_coverage(line, Module)} || Module <- Modules]})), erlang:halt(Status, Options).
