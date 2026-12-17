-module(clock).
-export([runClock/3, start/1, get/1]).

%Starten: erl
%Laden: c(modul).
%Aufrufen: modul:funktion(parameter).

start(Interval) ->
    io:format("Starting clock with interval: ~p~n", [Interval]),
    spawn(clock, runClock, [0, Interval, false])    
.

get(Pid) ->
    Pid ! {get, self()},
    receive
        {clock, Time} -> Time
    after 5000 ->
        -1
    end
.

runClock(Time, Interval, Paused) ->
    case (Paused) of
        true ->
            io:format("Clock is paused ~n"),
            ActualInterval = infinity;
        false ->
            ActualInterval = Interval
    end,
    receive
        {set, Value} ->
            io:format("Changed Time to: ~p~n", [Value]),
            runClock(Value, Interval, Paused);
        {get, Pid} ->
            io:format("Time Value requested by: ~p~n", [Pid]),
            Pid ! {clock, Time},
            runClock(Time, Interval, Paused);
        pause ->
            io:format("Timer paused ~n"),
            runClock(Time, Interval, true);
        resume ->
            io:format("Timer resumed ~n"),
            runClock(Time, Interval, false);
        stop ->
            io:format("Timer stopped at: ~p~n", [Time])
    after ActualInterval ->
        NewTime = Time + Interval,
        io:format("Timestep complete. Time: ~p~n", [NewTime]),
        runClock(NewTime, Interval, Paused)
    end.

%Drawback: after only measures time waiting for a message and no "time passed so far" exists


