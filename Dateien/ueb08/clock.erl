-module(clock).
-export([start/1, get/1, set/2, pause/1, resume/1, stop/1, trace_on/1, trace_off/1]).

start(SpeedMs) when is_integer(SpeedMs), SpeedMs > 0 ->
    Token = make_ref(),
    ClockPid = spawn(fun() -> clock_loop(0, false, Token, undefined, false) end),
    TickerPid = spawn(fun() -> ticker_loop(ClockPid, Token, SpeedMs) end),
    ClockPid ! {ticker_started, TickerPid},
    ClockPid;
start(_) ->
    erlang:error(badarg).

get(Pid) when is_pid(Pid) ->
    Pid ! {get, self()},
    receive
        {clock, Value} -> Value
    end;
get(_) ->
    erlang:error(badarg).

set(Pid, Value) when is_pid(Pid), is_integer(Value) ->
    Pid ! {set, Value},
    ok;
set(_, _) ->
    erlang:error(badarg).

pause(Pid) when is_pid(Pid) ->
    Pid ! pause,
    ok;
pause(_) ->
    erlang:error(badarg).

resume(Pid) when is_pid(Pid) ->
    Pid ! resume,
    ok;
resume(_) ->
    erlang:error(badarg).

stop(Pid) when is_pid(Pid) ->
    Pid ! stop,
    ok;
stop(_) ->
    erlang:error(badarg).

trace_on(Pid) when is_pid(Pid) ->
    Pid ! trace_on,
    ok;
trace_on(_) ->
    erlang:error(badarg).

trace_off(Pid) when is_pid(Pid) ->
    Pid ! trace_off,
    ok;
trace_off(_) ->
    erlang:error(badarg).

clock_loop(Value, Paused, Token, TickerPid, Trace) ->
    receive
        {set, NewValue} when is_integer(NewValue) ->
            log(Trace, "set ~p -> ~p~n", [Value, NewValue]),
            clock_loop(NewValue, Paused, Token, TickerPid, Trace);
        {get, Pid} when is_pid(Pid) ->
            log(Trace, "get -> ~p~n", [Value]),
            Pid ! {clock, Value},
            clock_loop(Value, Paused, Token, TickerPid, Trace);
        pause ->
            log(Trace, "paused at ~p~n", [Value]),
            clock_loop(Value, true, Token, TickerPid, Trace);
        resume ->
            log(Trace, "resumed at ~p~n", [Value]),
            clock_loop(Value, false, Token, TickerPid, Trace);
        {tick, Token} when not Paused ->
            NewValue = Value + 1,
            log(Trace, "tick -> ~p~n", [NewValue]),
            clock_loop(NewValue, Paused, Token, TickerPid, Trace);
        {tick, Token} ->
            log(Trace, "tick ignored while paused~n", []),
            clock_loop(Value, Paused, Token, TickerPid, Trace);
        {ticker_started, Pid} when is_pid(Pid) ->
            clock_loop(Value, Paused, Token, Pid, Trace);
        trace_on ->
            io:format("clock trace enabled~n", []),
            clock_loop(Value, Paused, Token, TickerPid, true);
        trace_off ->
            io:format("clock trace disabled~n", []),
            clock_loop(Value, Paused, Token, TickerPid, false);
        stop ->
            log(Trace, "stopping at ~p~n", [Value]),
            stop_ticker(TickerPid, Token),
            ok
    end.

ticker_loop(ClockPid, Token, SpeedMs) ->
    Monitor = erlang:monitor(process, ClockPid),
    ticker_wait(ClockPid, Token, SpeedMs, Monitor).

ticker_wait(ClockPid, Token, SpeedMs, Monitor) ->
    receive
        {stop, Token} ->
            erlang:demonitor(Monitor, [flush]),
            ok;
        {'DOWN', Monitor, process, ClockPid, _Reason} ->
            ok
    after SpeedMs ->
        ClockPid ! {tick, Token},
        ticker_wait(ClockPid, Token, SpeedMs, Monitor)
    end.

stop_ticker(Pid, Token) when is_pid(Pid) ->
    Pid ! {stop, Token};
stop_ticker(_, _) ->
    ok.

log(true, Format, Args) ->
    io:format(Format, Args);
log(false, _Format, _Args) ->
    ok.
