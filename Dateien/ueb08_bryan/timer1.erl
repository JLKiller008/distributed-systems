-module(timer1).
-export([runClock/6, start/2, get/1, ticker/2]).

%Starten: erl
%Laden: c(modul).
%Aufrufen: modul:funktion(parameter).

scream() ->
    io:format("AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA~n")
.

start(Interval, TimerValue) ->
    io:format("Starting clock with interval: ~p~n", [Interval]),
    spawn(timer1, runClock, [0, Interval, false, false, TimerValue, (fun() -> scream() end)])    
.

get(Pid) ->
    Pid ! {get, self()},
    receive
        {clock, Time} -> Time
    after 5000 ->
        -1
    end
.

ticker(Interval, OwnerPid) ->
    timer:sleep(Interval),
    OwnerPid ! {tick, Interval, self()},
    ticker(Interval, OwnerPid)
.


%Ticker id merken besser als make_ref()?
runClock(Time, Interval, Paused, Ticker, TimerValue, Function) ->
    case (Ticker) of
        false ->
            process_flag(trap_exit, true),
            Self = self(),
            NewTicker = spawn_link(timer1, ticker, [Interval, Self]);
        TickerID -> NewTicker = TickerID
    end, 

    receive
        {tick, TimePassed, NewTicker} ->
            case (Paused) of
                true -> 
                    io:format("Timer is paused.~n"),
                    runClock((Time), (Interval), Paused, NewTicker, TimerValue, Function);
                false ->  
                    NewTime = Time + TimePassed,
                    io:format("Timestep passed. Time: ~p~n", [NewTime]),
                    case (NewTime >= TimerValue) of
                        true -> 
                            exit(NewTicker, "Timer stopped"),
                            Function();
                        false -> runClock((NewTime), (Interval), Paused, NewTicker, TimerValue, Function)
                    end
            end;
        {'EXIT', NewTicker, Reason} ->
            io:format("Ticker died: ~p~n", [Reason]);
        {set, Value} ->
            io:format("Changed Time to: ~p~n", [Value]),
            runClock(Value, Interval, Paused, NewTicker, TimerValue, Function);
        {get, Pid} ->
            io:format("Time Value requested by: ~p~n", [Pid]),
            Pid ! {clock, Time},
            runClock(Time, Interval, Paused, NewTicker, TimerValue, Function);
        pause ->
            io:format("Timer paused ~n"),
            runClock(Time, Interval, true, NewTicker, TimerValue, Function);
        resume ->
            io:format("Timer resumed ~n"),
            runClock(Time, Interval, false, NewTicker, TimerValue, Function);
        stop ->
            exit(NewTicker, "Timer stopped"),
            io:format("Timer stopped at: ~p~n", [Time])
    end.




