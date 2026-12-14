% Exercise 9: Filters and Pipelines in Erlang

-module(ex9).
-export([echo/0, start/0, p2/2, startP2/0, collector/2, startCollector/0]).

echo() ->
   receive
   	   stop -> ok;
   	   Msg -> io:format("Echo: ~p\n",[Msg]), echo()
   end.

p2(Receiver, Count) ->
    receive
        {set_sender, Pid} ->
            p2(Pid, Count);
        {filter, Msg} ->
            NewCount = Count + 1,
            case (NewCount =:= 2) of
                true ->
                    Receiver ! {filter, Msg},
                    p2(Receiver, 0);
                false ->
                    p2(Receiver, (NewCount))
            end
    end
.

startP2() ->
   Pid = spawn(?MODULE, echo, []),
   spawn(?MODULE, p2, [Pid, 0])
.

collector(Receiver, List) ->
    receive
        {set_sender, Pid} ->
            collector(Pid, List);
        reset -> collector(Receiver, []);
        {filter, Msg} ->
            NewList = List ++ [Msg],
            Receiver ! {filter, NewList},
            collector(Receiver, NewList)
    end
.

startCollector() ->
    Pid = spawn(?MODULE, echo, []),
    spawn(?MODULE, collector, [Pid, []])
.

start() ->
    Echo = spawn(?MODULE, echo, []),
    Collector = spawn(?MODULE, collector, [Echo, []]),
    P2 = spawn(?MODULE, p2, [Collector, 0]),

    P2 ! {filter, 120},
    P2 ! {filter, 109},
    P2 ! {filter, 150},
    P2 ! {filter, 101},
    P2 ! {filter, 155},
    P2 ! {filter, 114},
    P2 ! {filter, 189},
    P2 ! {filter, 114},
    P2 ! {filter, 27},
    P2 ! {filter, 121},
    P2 ! {filter, 68},
    P2 ! {filter, 32},
    P2 ! {filter, 198},
    P2 ! {filter, 99},
    P2 ! {filter, 33},
    P2 ! {filter, 104},
    P2 ! {filter, 164},
    P2 ! {filter, 114},
    P2 ! {filter, 212},
    P2 ! {filter, 105},
    P2 ! {filter, 194},
    P2 ! {filter, 115},
    P2 ! {filter, 24},
    P2 ! {filter, 116},
    P2 ! {filter, 148},
    P2 ! {filter, 109},
    P2 ! {filter, 173},
    P2 ! {filter, 97},
    P2 ! {filter, 8},
    P2 ! {filter, 115},
    P2 ! {filter, 191},
    P2 ! {filter, 33},

    ok.

