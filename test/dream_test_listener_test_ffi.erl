-module(dream_test_listener_test_ffi).
-export([start_listener/0, stop_listener/1, run_connection/1]).

%% The Gherkin setup process owns the listener. Only the loopback interface
%% can reach it, and the OS selects a free port for each run.
start_listener() ->
    case gen_tcp:listen(0, [{ip, {127, 0, 0, 1}}, {active, false}]) of
        {ok, Listener} ->
            {ok, Port} = inet:port(Listener),
            {ok, {Listener, Port}};
        {error, Reason} ->
            {error, atom_to_binary(Reason)}
    end.

stop_listener(Listener) ->
    ok = gen_tcp:close(Listener),
    nil.

%% A completed handshake proves the listener is reachable. The same probe
%% after teardown must fail specifically with connection refused.
run_connection(Port) ->
    case gen_tcp:connect({127, 0, 0, 1}, Port, [{active, false}]) of
        {ok, Client} ->
            ok = gen_tcp:close(Client),
            {ok, nil};
        {error, Reason} ->
            {error, atom_to_binary(Reason)}
    end.
