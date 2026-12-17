-module(exercise_timer).
-export([start/1, set/3, cancel/1, stop/1]).

start(SpeedMs) when is_integer(SpeedMs), SpeedMs > 0 ->
    Token = make_ref(),
    TimerPid = spawn(fun() -> timer_loop(none, Token, undefined) end),
    TickerPid = spawn(fun() -> ticker_loop(TimerPid, Token, SpeedMs) end),
    TimerPid ! {ticker_started, TickerPid},
    TimerPid;
start(_) ->
    erlang:error(badarg).

set(Pid, Ticks, Fun)
  when is_pid(Pid), is_integer(Ticks), Ticks >= 0, is_function(Fun, 0) ->
    Pid ! {set, Ticks, Fun},
    ok;
set(_, _, _) ->
    erlang:error(badarg).

cancel(Pid) when is_pid(Pid) ->
    Pid ! cancel,
    ok;
cancel(_) ->
    erlang:error(badarg).

stop(Pid) when is_pid(Pid) ->
    Pid ! stop,
    ok;
stop(_) ->
    erlang:error(badarg).

timer_loop(Remaining, Token, TickerPid) ->
    receive
        {set, 0, Fun} when is_function(Fun, 0) ->
            Fun(),
            timer_loop(none, Token, TickerPid);
        {set, Ticks, Fun}
          when is_integer(Ticks), Ticks > 0, is_function(Fun, 0) ->
            timer_loop({Ticks, Fun}, Token, TickerPid);
        cancel ->
            timer_loop(none, Token, TickerPid);
        {tick, Token} ->
            timer_loop(tick(Remaining), Token, TickerPid);
        {ticker_started, Pid} when is_pid(Pid) ->
            timer_loop(Remaining, Token, Pid);
        stop ->
            stop_ticker(TickerPid, Token),
            ok
    end.

tick(none) ->
    none;
tick({1, Fun}) ->
    Fun(),
    none;
tick({Ticks, Fun}) ->
    {Ticks - 1, Fun}.

ticker_loop(TimerPid, Token, SpeedMs) ->
    Monitor = erlang:monitor(process, TimerPid),
    ticker_wait(TimerPid, Token, SpeedMs, Monitor).

ticker_wait(TimerPid, Token, SpeedMs, Monitor) ->
    receive
        {stop, Token} ->
            erlang:demonitor(Monitor, [flush]),
            ok;
        {'DOWN', Monitor, process, TimerPid, _Reason} ->
            ok
    after SpeedMs ->
        TimerPid ! {tick, Token},
        ticker_wait(TimerPid, Token, SpeedMs, Monitor)
    end.

stop_ticker(Pid, Token) when is_pid(Pid) ->
    Pid ! {stop, Token};
stop_ticker(_, _) ->
    ok.
