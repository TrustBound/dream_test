-module(dream_test_clock_test_ffi).
-export([stop_waiting_reader/1]).

%% This isolated reader's only blocking operation is get_next_timer.
%% Wait until it has sent its call, then confirm exit before scheduling.
stop_waiting_reader(Pid) ->
    case erlang:process_info(Pid, status) of
        {status, waiting} ->
            Monitor = monitor(process, Pid),
            exit(Pid, kill),
            receive {'DOWN', Monitor, process, Pid, killed} -> nil end;
        {status, _} ->
            erlang:yield(),
            stop_waiting_reader(Pid)
    end.
