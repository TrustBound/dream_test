-module(command_line_ffi).
-export([arguments/0]).

%% The plain command-line arguments, as UTF-8 binaries.
arguments() ->
    [unicode:characters_to_binary(Argument) || Argument <- init:get_plain_arguments()].
