%% Aufgabe 2: Timer-Prozesse.
%% Der Modulname ist absichtlich nicht "timer": so heisst bereits ein Modul von Erlang/OTP.
-module(mytimer).
-export([start/1, set/3, cancel/1, pause/1, resume/1, remaining/1, stop/1, test/0]).

%% Interval = Millisekunden pro Tick
start(Interval) when is_integer(Interval), Interval > 0 ->
    spawn(fun() -> init(Interval) end).

%% Nach Span Ticks wird Fun() einmal ausgefuehrt. Ein neues set ersetzt das alte.
set(Timer, Span, Fun) when is_integer(Span), Span >= 0, is_function(Fun, 0) ->
    Timer ! {set, Span, Fun},
    ok.

cancel(Timer) -> Timer ! cancel, ok.
pause(Timer) -> Timer ! pause, ok.
resume(Timer) -> Timer ! resume, ok.
stop(Timer) -> Timer ! stop, ok.

%% Restliche Ticks (0 = nichts gestellt)
remaining(Timer) ->
    Timer ! {remaining, self()},
    receive
        {remaining, Value} -> Value
    after 1000 ->
        {error, timeout}
    end.

init(Interval) ->
    Ref = make_ref(),
    Ticker = spawn_link(clock, ticker, [self(), Ref, Interval]),   % Ticker aus Aufgabe 1
    loop(Ref, Ticker, none, false).

%% Job = none | {RestTicks, Fun}
loop(Ref, Ticker, Job, Paused) ->
    receive
        {set, 0, Fun} ->
            spawn(Fun),
            loop(Ref, Ticker, none, Paused);
        {set, Span, Fun} ->
            loop(Ref, Ticker, {Span, Fun}, Paused);
        cancel ->
            loop(Ref, Ticker, none, Paused);
        pause ->
            loop(Ref, Ticker, Job, true);
        resume ->
            loop(Ref, Ticker, Job, false);
        {remaining, Pid} ->
            Pid ! {remaining, left(Job)},
            loop(Ref, Ticker, Job, Paused);
        {tick, Ref} when not Paused ->
            loop(Ref, Ticker, count_down(Job), Paused);
        {tick, Ref} ->
            loop(Ref, Ticker, Job, Paused);
        stop ->
            Ticker ! {stop, Ref},
            ok
    end.

left(none) -> 0;
left({Ticks, _Fun}) -> Ticks.

count_down(none) ->
    none;
count_down({1, Fun}) ->
    spawn(Fun),                 % eigener Prozess: Fun kann den Timer weder blockieren noch abstuerzen lassen
    none;
count_down({Ticks, Fun}) ->
    {Ticks - 1, Fun}.

test() ->
    T = start(100),
    Parent = self(),
    set(T, 5, fun() -> Parent ! fired end),
    receive
        fired -> io:format("Timer nach 5 Ticks abgelaufen~n")
    after 2000 ->
        io:format("FEHLER: Timer nicht abgelaufen~n")
    end,
    set(T, 5, fun() -> io:format("FEHLER: trotz cancel ausgefuehrt~n") end),
    cancel(T),
    timer:sleep(800),
    io:format("Rest nach cancel: ~p~n", [remaining(T)]),
    stop(T).
