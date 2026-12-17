-module(ex10).
-export([
    start/0,
    start_server/0, start_server/1,
    start_time_server/0, start_time_server/1,
    start_clock/0, start_clock/1, start_clock/2,
    get/1, get_clock/1, set/2, set_clock/2, show/1, stop/1,
    start_client/2, start_cristian_client/2,
    adjust/1, adjust/2, self_adjust/2, self_adjust/3,
    start_daemon/1, start_berkeley_daemon/1,
    start_berkeley_client/1,
    cristian_demo/0, berkeley_demo/0,
    time_server/2, cristian_client/3,
    berkeley_client/1, berkeley_daemon/1
]).

start() ->
    cristian_demo().

%%% Central time server -------------------------------------------------------

start_server() ->
    start_server(100).

start_server(SpeedMs) ->
    ClockPid = start_clock(0, SpeedMs),
    ServerPid = spawn(?MODULE, time_server, [ClockPid, undefined]),
    ServerPid.

start_time_server() ->
    start_server().

start_time_server(SpeedMs) ->
    start_server(SpeedMs).

time_server(ClockPid, Trace) ->
    receive
        {get, Pid} when is_pid(Pid), is_pid(ClockPid) ->
            T2 = clock_value(ClockPid),
            Cutc = timestamp_us(erlang:timestamp()),
            T3 = clock_value(ClockPid),
            Pid ! {Cutc, T2, T3},
            time_server(ClockPid, Trace);
        show ->
            io:format("time server=~p, clock=~p us, system=~p us~n",
                      [self(), clock_value(ClockPid),
                       timestamp_us(erlang:timestamp())]),
            time_server(ClockPid, Trace);
        stop ->
            stop_clock(ClockPid),
            ok;
        _ ->
            time_server(ClockPid, Trace)
    end.

%%% Cristian clients ----------------------------------------------------------

start_client(ServerPid, SpeedMs) ->
    ClockPid = start_clock(0, SpeedMs),
    ClientPid = spawn(?MODULE, cristian_client, [ServerPid, ClockPid, undefined]),
    ClientPid.

start_cristian_client(ServerPid, SpeedMs) ->
    start_client(ServerPid, SpeedMs).

cristian_client(ServerPid, ClockPid, AutoTimer) ->
    receive
        adjust ->
            perform_cristian_adjust(ServerPid, ClockPid),
            cristian_client(ServerPid, ClockPid, AutoTimer);
        {self_adjust, IntervalMs} ->
            NewTimer = schedule_self_adjust(self(), IntervalMs, AutoTimer),
            cristian_client(ServerPid, ClockPid, NewTimer);
        {schedule_again, IntervalMs} ->
            perform_cristian_adjust(ServerPid, ClockPid),
            NewTimer = erlang:send_after(IntervalMs, self(),
                                         {schedule_again, IntervalMs}),
            cristian_client(ServerPid, ClockPid, NewTimer);
        stop_self_adjust ->
            cancel_timer(AutoTimer),
            cristian_client(ServerPid, ClockPid, undefined);
        show ->
            io:format("Cristian client=~p, clock=~p us, server=~p~n",
                      [self(), clock_value(ClockPid), ServerPid]),
            cristian_client(ServerPid, ClockPid, AutoTimer);
        get ->
            cristian_client(ServerPid, ClockPid, AutoTimer);
        {get, Pid} when is_pid(Pid) ->
            Pid ! {clock, clock_value(ClockPid)},
            cristian_client(ServerPid, ClockPid, AutoTimer);
        {set, Value} when is_integer(Value) ->
            set_clock(ClockPid, Value),
            cristian_client(ServerPid, ClockPid, AutoTimer);
        stop ->
            cancel_timer(AutoTimer),
            stop_clock(ClockPid),
            ok;
        _SelfAdjustMessage ->
            cristian_client(ServerPid, ClockPid, AutoTimer)
    end.

perform_cristian_adjust(ServerPid, ClockPid) ->
    T1 = clock_value(ClockPid),
    ServerPid ! {get, self()},
    receive
        {Cutc, T2, T3} ->
            T4 = clock_value(ClockPid),
            Turnaround = T4 - T1,
            OffsetOnServer = T3 - T2,
            OneWayEstimate = (Turnaround - OffsetOnServer) div 2,
            Corrected = Cutc + OneWayEstimate,
            set_clock(ClockPid, Corrected),
            io:format("Cristian adjust: t1=~p t2=~p t3=~p t4=~p "
                      "CUTC=~p corrected=~p~n",
                      [T1, T2, T3, T4, Cutc, Corrected])
    after 1000 ->
        io:format("Cristian adjust: time server ~p did not reply~n", [ServerPid])
    end.

adjust(ClientPid) ->
    is_pid_or_error(ClientPid),
    ClientPid ! adjust,
    ok.

adjust(ClientPid, ServerPid) ->
    is_pid_or_error(ClientPid),
    is_pid_or_error(ServerPid),
    ClientPid ! adjust,
    %% ServerPid is retained as an explicit API argument and is also verified.
    %% The client has already stored its server PID.
    ok.

self_adjust(ClientPid, IntervalMs) ->
    self_adjust(ClientPid, IntervalMs, 1).

self_adjust(ClientPid, IntervalMs, InitialDelayMs) ->
    is_pid_or_error(ClientPid),
    erlang:send_after(InitialDelayMs, ClientPid,
                      {self_adjust, IntervalMs}),
    ok.

schedule_self_adjust(ClientPid, IntervalMs, OldTimer) ->
    cancel_timer(OldTimer),
    Timer = erlang:send_after(IntervalMs, ClientPid,
                              {schedule_again, IntervalMs}),
    Timer.

cancel_timer(undefined) ->
    ok;
cancel_timer(Timer) ->
    erlang:cancel_timer(Timer),
    ok.

%%% Local clock ---------------------------------------------------------------

start_clock() ->
    start_clock(0, 100).

start_clock(SpeedMs) when is_integer(SpeedMs), SpeedMs > 0 ->
    start_clock(0, SpeedMs).

start_clock(Value, SpeedMs)
  when is_integer(Value), is_integer(SpeedMs), SpeedMs > 0 ->
    ClockPid = clock:start(SpeedMs),
    clock:set(ClockPid, Value),
    ClockPid.

clock_value(Pid) ->
    clock:get(Pid).

get(Pid) ->
    clock_value(Pid).

get_clock(Pid) ->
    clock_value(Pid).

set(Pid, Value) ->
    set_clock(Pid, Value).

set_clock(Pid, Value) ->
    is_pid_or_error(Pid),
    clock:set(Pid, Value).

show(Pid) ->
    case is_process_alive(Pid) of
        true ->
            Pid ! show,
            ok;
        false ->
            io:format("process ~p is not alive~n", [Pid]),
            ok
    end.

stop(Pid) ->
    is_pid_or_error(Pid),
    Pid ! stop,
    ok.

stop_clock(Pid) ->
    clock:stop(Pid).

%%% Berkeley clients and daemon ----------------------------------------------

start_berkeley_client(ClockPid) ->
    spawn(?MODULE, berkeley_client, [ClockPid]).

berkeley_client(ClockPid) ->
    receive
        {get_skew, SystemTime, Pid} ->
            Skew = clock_value(ClockPid) - SystemTime,
            Pid ! {skew, self(), Skew},
            berkeley_client(ClockPid);
        {adjust, Delta} when is_integer(Delta) ->
            set_clock(ClockPid, clock_value(ClockPid) + Delta),
            berkeley_client(ClockPid);
        show ->
            io:format("Berkeley client=~p, clock=~p us~n",
                      [self(), clock_value(ClockPid)]),
            berkeley_client(ClockPid);
        stop ->
            stop_clock(ClockPid),
            ok;
        _ ->
            berkeley_client(ClockPid)
    end.

start_daemon(ClientPids) ->
    spawn(?MODULE, berkeley_daemon, [ClientPids]).

start_berkeley_daemon(ClientPids) ->
    start_daemon(ClientPids).

berkeley_daemon(ClientPids) ->
    receive
        synchronize ->
            SystemTime = timestamp_us(erlang:timestamp()),
            lists:foreach(
              fun(Pid) ->
                  Pid ! {get_skew, SystemTime, self()}
              end,
              ClientPids),
            Skews = collect_skews(length(ClientPids), []),
            %% Include the daemon itself with skew zero in the Berkeley average.
            SkewValues = [Skew || {_Pid, Skew} <- Skews],
            WithDaemon = [0 | SkewValues],
            Average = lists:sum(WithDaemon) div length(WithDaemon),
            lists:foreach(
              fun({Pid, Skew}) ->
                  Pid ! {adjust, Average - Skew}
              end,
              Skews),
            io:format("Berkeley synchronize: system=~p, skews=~p, average=~p~n",
                      [SystemTime, Skews, Average]),
            berkeley_daemon(ClientPids);
        show ->
            io:format("Berkeley daemon=~p, clients=~p~n",
                      [self(), ClientPids]),
            berkeley_daemon(ClientPids);
        stop ->
            ok;
        _ ->
            berkeley_daemon(ClientPids)
    end.

collect_skews(0, Acc) ->
    lists:reverse(Acc);
collect_skews(Count, Acc) ->
    receive
        {skew, Pid, Skew} ->
            collect_skews(Count - 1, [{Pid, Skew} | Acc])
    after 1000 ->
        lists:reverse(Acc)
    end.

%%% Demonstrations ------------------------------------------------------------

cristian_demo() ->
    Server = start_server(100),
    C1 = start_client(Server, 100),
    C2 = start_client(Server, 140),
    C3 = start_client(Server, 180),
    C1 ! {set, 500000},
    C2 ! {set, 800000},
    C3 ! {set, 1200000},
    Server ! show,
    lists:foreach(fun(C) -> C ! adjust end, [C1, C2, C3]),
    timer:sleep(50),
    lists:foreach(fun(C) -> C ! show end, [C1, C2, C3]),
    {Server, [C1, C2, C3]}.

berkeley_demo() ->
    C1Clock = start_clock(0, 100),
    C2Clock = start_clock(200000, 130),
    C3Clock = start_clock(-100000, 160),
    C4Clock = start_clock(400000, 190),
    C1 = start_berkeley_client(C1Clock),
    C2 = start_berkeley_client(C2Clock),
    C3 = start_berkeley_client(C3Clock),
    C4 = start_berkeley_client(C4Clock),
    Daemon = start_daemon([C1, C2, C3, C4]),
    Daemon ! synchronize,
    timer:sleep(100),
    io:format("Client clocks after Berkeley synchronization: "),
    lists:foreach(fun(C) -> C ! show end, [C1, C2, C3, C4]),
    timer:sleep(100),
    {Daemon, [C1, C2, C3, C4]}.

timestamp_us({MegaSecs, Secs, MicroSecs}) ->
    (MegaSecs * 1000000 + Secs) * 1000000 + MicroSecs.

is_pid_or_error(Pid) ->
    case is_pid(Pid) of
        true -> ok;
        false -> erlang:error(badarg)
    end.
