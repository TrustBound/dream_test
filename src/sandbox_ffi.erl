%% Erlang FFI helpers for dream_test/sandbox.
%%
%% We use this to optionally run a test function while catching crashes so we
%% can suppress noisy crash reports while still reporting SandboxCrashed.
-module(sandbox_ffi).

-export([run_catching/2]).

run_catching(Fun, Input) ->
  try
    {ok, Fun(Input)}
  catch
    Class:Reason:Stack ->
      %% Keep it simple and stable for tests: include class + reason.
      %% A Gleam String is a UTF-8 binary, not a charlist.
      Text = unicode:characters_to_binary(
        io_lib:format("~p:~p", [Class, Reason])
      ),
      {error, {callback_crashed, atom_to_binary(Class, utf8), Reason, Stack, Text}}
  end.



