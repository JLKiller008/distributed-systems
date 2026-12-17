-module(clock).
%% get/1 gibt es auch als eingebaute Funktion (Prozess-Dictionary),
%% deshalb wird der automatische Import abgeschaltet.
-compile({no_auto_import, [get/1]}).
-export([start/1, start_after/1, get/1, set/2, pause/1, resume/1, stop/1, log/2, test/0]).
-export([ticker/3]).

%% 1b) Parameter = Millisekunden pro Tick (kleiner = schnellere Uhr).
%% start/1 ist die endgueltige Version mit Ticker-Prozess (1d).
start(Interval) when is_integer(Interval), Interval > 0 ->
    spawn(fun() -> init(Interval) end).

%% Version aus 1a) mit receive ... after direkt in der Uhr (zum Vergleich).
start_after(Interval) when is_integer(Interval), Interval > 0 ->
    spawn(fun() -> loop_after(Interval, new_state()) end).

new_state() ->
    #{time => 0, paused => false, log => false}.

%% ---------- Funktionen fuer den Aufrufer ----------

%% 1c) asynchrone get-Nachricht senden, auf {clock, Value} warten, Wert auspacken
get(Clock) ->
    Clock ! {get, self()},
    receive
        {clock, Value} -> Value
    after 1000 ->
        {error, timeout}
    end.

set(Clock, Value) -> Clock ! {set, Value}, ok.
pause(Clock) -> Clock ! pause, ok.
resume(Clock) -> Clock ! resume, ok.
stop(Clock) -> Clock ! stop, ok.
log(Clock, OnOff) -> Clock ! {log, OnOff}, ok.

%% ---------- 1a) Uhr mit receive ... after ----------

loop_after(Interval, State = #{paused := Paused}) ->
    Timeout = case Paused of
                  true -> infinity;
                  false -> Interval
              end,
    receive
        stop ->
            trace(State, "stop", []);
        Msg ->
            loop_after(Interval, handle(Msg, State))
    after Timeout ->
        loop_after(Interval, tick(State))
    end.

%% ---------- 1d) Uhr mit Ticker-Unterprozess ----------

init(Interval) ->
    Ref = make_ref(),                                  % "Geheimnis" zwischen Uhr und Ticker
    Ticker = spawn_link(?MODULE, ticker, [self(), Ref, Interval]),
    loop(Ref, Ticker, new_state()).

loop(Ref, Ticker, State) ->
    receive
        {tick, Ref} ->                                 % Ref ist gebunden: nur eigene Ticks passen
            loop(Ref, Ticker, tick(State));
        stop ->
            Ticker ! {stop, Ref},                      % ein normales Ende beendet den Link-Partner nicht
            trace(State, "stop", []);
        Msg ->
            loop(Ref, Ticker, handle(Msg, State))
    end.

ticker(Clock, Ref, Interval) ->
    receive
        {stop, Ref} -> ok
    after Interval ->
        Clock ! {tick, Ref},
        ticker(Clock, Ref, Interval)
    end.

%% ---------- gemeinsame Nachrichtenbehandlung ----------

handle({set, Value}, State) when is_integer(Value) ->
    trace(State, "set ~p", [Value]),
    State#{time := Value};
handle({get, Pid}, State = #{time := Time}) ->
    trace(State, "get von ~p -> ~p", [Pid, Time]),
    Pid ! {clock, Time},
    State;
handle(pause, State) ->
    trace(State, "pause", []),
    State#{paused := true};
handle(resume, State) ->
    trace(State, "resume", []),
    State#{paused := false};
handle({log, on}, State) ->
    State#{log := true};
handle({log, off}, State) ->
    State#{log := false};
handle(Other, State) ->                               % z.B. gefaelschte ticks: verwerfen
    trace(State, "ignoriert: ~p", [Other]),
    State.

tick(State = #{paused := true}) ->
    State;
tick(State = #{time := Time}) ->
    trace(State, "tick -> ~p", [Time + 1]),
    State#{time := Time + 1}.

%% Trace-Ausgabe nur, wenn logging eingeschaltet ist
trace(#{log := true}, Format, Args) ->
    io:format("[clock ~p] " ++ Format ++ "~n", [self() | Args]);
trace(_State, _Format, _Args) ->
    ok.

%% ---------- Test ----------

test() ->
    C = start(100),
    timer:sleep(550),
    io:format("nach 550 ms: ~p~n", [get(C)]),
    pause(C),
    A = get(C),
    timer:sleep(300),
    B = get(C),
    io:format("pausiert: ~p und ~p~n", [A, B]),
    set(C, 1000),
    resume(C),
    timer:sleep(250),
    io:format("nach set(1000) und resume: ~p~n", [get(C)]),
    log(C, on),
    C ! {tick, make_ref()},                            % gefaelschter Tick wird ignoriert
    timer:sleep(150),
    stop(C),
    drawback().

%% Zeigt den Nachteil von receive ... after: jede Nachricht startet den Timeout neu.
drawback() ->
    Slow = start_after(100),
    Good = start(100),
    poll(Slow, Good, 20),
    io:format("nach staendigem Abfragen: receive-after-Uhr ~p, Ticker-Uhr ~p~n",
              [get(Slow), get(Good)]),
    stop(Slow),
    stop(Good).

poll(_Slow, _Good, 0) ->
    ok;
poll(Slow, Good, N) ->
    get(Slow),
    get(Good),
    timer:sleep(50),
    poll(Slow, Good, N - 1).
