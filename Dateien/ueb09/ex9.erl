% Exercise 9: Filters and Pipelines in Erlang

-module(ex9).
-export([echo/0, filter/3, collector/2, test_p2/0, test_c/0, start/0]).

echo() ->
    receive
        stop -> ok;
        Msg -> io:format("Echo: ~p\n",[Msg]), echo()
    end.

% Filterprozess P_i (leitet jede i-te Nachricht weiter)
% Interval: i (z.B. 2 für P2)
% Count: Aktueller Zähler
% Target: PID des Empfängerprozesses
filter(Interval, Count, Target) ->
    receive
        stop -> 
            ok;
        {set_sender, Pid} -> 
            filter(Interval, Count, Pid);
        {filter, Msg} ->
            if
                Count rem Interval == 0 ->
                    if Target =/= undefined -> Target ! {filter, Msg}; true -> ok end,
                    filter(Interval, 1, Target);
                true ->
                    filter(Interval, Count + 1, Target)
            end
    end.

% Collectorprozess C (sammelt alle Nachrichten und leitet sie weiter)
% List: Sortiere Sammlung der Nachrichten
% Target: PID des Empfängerprozesses
collector(List, Target) ->
    receive
        stop -> 
            ok;
        {set_sender, Pid} -> 
            collector(List, Pid);
        reset -> 
            collector([], Target);
        {filter, Msg} ->
            NewList = List ++ [Msg],
            if Target =/= undefined -> Target ! {filter, NewList}; true -> ok end,
            collector(NewList, Target)
    end.

% Testfunktion für Aufgabe 1 (P2 -> Echo)
test_p2() ->
    Echo = spawn(?MODULE, echo, []),
    P2 = spawn(?MODULE, filter, [2, 1, undefined]),
    P2 ! {set_sender, Echo},
    P2 ! {filter, 1},
    P2 ! {filter, 2},
    P2 ! {filter, 3},
    P2 ! {filter, 4},
    P2 ! {filter, 5},
    ok.

% Testfunktion für Aufgabe 2 (C -> Echo)
test_c() ->
    Echo = spawn(?MODULE, echo, []),
    C = spawn(?MODULE, collector, [[], undefined]),
    C ! {set_sender, Echo},
    C ! reset,
    C ! {filter, 1},
    C ! {filter, b},
    C ! {filter, 3},
    ok.

% Aufgabe 3: Filter-Pipeline (P2 -> C -> Echo) mit unveränderter Sequenz
start() ->
    Echo = spawn(?MODULE, echo,[]),
    C = spawn(?MODULE, collector, [[], undefined]),
    P2 = spawn(?MODULE, filter, [2, 1, undefined]),
    
    % Pipeline verknüpfen: P2 -> C -> Echo
    C ! {set_sender, Echo},
    P2 ! {set_sender, C},

    % Nachrichten an P2 senden
    P2!{filter,120},
    P2!{filter,109},
    P2!{filter,150},
    P2!{filter,101},
    P2!{filter,155},
    P2!{filter,114},
    P2!{filter,189},
    P2!{filter,114},
    P2!{filter,27},
    P2!{filter,121},
    P2!{filter,68},
    P2!{filter,32},
    P2!{filter,198},
    P2!{filter,99},
    P2!{filter,33},
    P2!{filter,104},
    P2!{filter,164},
    P2!{filter,114},
    P2!{filter,212},
    P2!{filter,105},
    P2!{filter,194},
    P2!{filter,115},
    P2!{filter,24},
    P2!{filter,116},
    P2!{filter,148},
    P2!{filter,109},
    P2!{filter,173},
    P2!{filter,97},
    P2!{filter,8},
    P2!{filter,115},
    P2!{filter,191},
    P2!{filter,33},
    % Liefert: "merry christmas"
    ok.