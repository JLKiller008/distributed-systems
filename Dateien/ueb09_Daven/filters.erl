-module(filters).
-export([start_echo/0, start_filter/1, start_collector/0, test1/0, test2/0, test3/0]).
-export([echo/0, filter/3, collector/2]).

%% ---------- Echo (aus der Aufgabe) ----------
echo() ->
    receive
        stop -> ok;
        Msg -> io:format("Echo: ~p~n", [Msg]), echo()
    end.

start_echo() ->
    spawn(?MODULE, echo, []).

%% ---------- Filter P_i: leitet nur jede i-te Nachricht weiter ----------
start_filter(I) when is_integer(I), I >= 1 ->
    spawn(?MODULE, filter, [I, 0, undefined]).

%% Count = Anzahl Nachrichten seit der letzten Weiterleitung
filter(I, Count, Next) ->
    receive
        {set_sender, Pid} ->
            filter(I, Count, Pid);
        {filter, Msg} ->
            case Count + 1 of
                I ->                                   % die i-te Nachricht
                    forward(Next, {filter, Msg}),
                    filter(I, 0, Next);
                NewCount ->
                    filter(I, NewCount, Next)
            end;
        stop ->
            ok;
        _Other ->
            filter(I, Count, Next)
    end.

%% ---------- Collector C: sammelt und leitet die ganze Liste weiter ----------
start_collector() ->
    spawn(?MODULE, collector, [[], undefined]).

collector(Items, Next) ->
    receive
        {set_sender, Pid} ->
            collector(Items, Pid);
        reset ->
            collector([], Next);
        {filter, Msg} ->
            NewItems = Items ++ [Msg],                 % hinten anhaengen
            forward(Next, {filter, NewItems}),
            collector(NewItems, Next);
        stop ->
            ok;
        _Other ->
            collector(Items, Next)
    end.

%% ohne konfiguriertes Ziel wird die Nachricht verworfen
forward(undefined, _Msg) -> ok;
forward(Pid, Msg) -> Pid ! Msg.

%% ---------- Tests zu den drei Aufgaben ----------

%% 1) P2 -> Echo
test1() ->
    Echo = start_echo(),
    P2 = start_filter(2),
    P2 ! {set_sender, Echo},
    send_all(P2, [1, 2, 3, 4, 5]),
    finish([P2, Echo]).

%% 2) C -> Echo
test2() ->
    Echo = start_echo(),
    C = start_collector(),
    C ! {set_sender, Echo},
    C ! reset,
    send_all(C, [1, b, 3]),
    finish([C, Echo]).

%% 3) Pipeline P2 -> C -> Echo
test3() ->
    Echo = start_echo(),
    C = start_collector(),
    C ! {set_sender, Echo},
    P2 = start_filter(2),
    P2 ! {set_sender, C},
    send_all(P2, [120, 109, 150, 101, 155, 114, 189, 114, 27, 121, 68, 32, 198, 99, 33, 104,
                  164, 114, 212, 105, 194, 115, 24, 116, 148, 109, 173, 97, 8, 115, 191, 33]),
    finish([P2, C, Echo]).

send_all(Pid, Values) ->
    lists:foreach(fun(V) -> Pid ! {filter, V} end, Values).

%% kurz warten, bis alles ausgegeben ist, dann die Prozesse beenden
finish(Pids) ->
    timer:sleep(200),
    lists:foreach(fun(P) -> P ! stop end, Pids),
    ok.
