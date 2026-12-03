# Uebung 08: Erlang timers and clocks

Compile and start the Erlang shell from this directory:

```sh
erlc clock.erl exercise_timer.erl
erl
```

In the Erlang shell, load the modules and try a clock. The speed is the number
of milliseconds per tick:

```erlang
c(clock).
C = clock:start(1000).
clock:get(C).
clock:set(C, 10).
clock:pause(C).
clock:resume(C).
clock:trace_on(C).
clock:trace_off(C).
clock:stop(C).
```

The timer also takes milliseconds per tick. Set it to run a zero-argument
function after a number of ticks:

```erlang
c(exercise_timer).
T = exercise_timer:start(1000).
exercise_timer:set(T, 3, fun() -> io:format("Timer elapsed!~n") end).
exercise_timer:cancel(T).
exercise_timer:stop(T).
```

`set/3` replaces the current countdown; `cancel/1` clears it. A zero-tick
countdown invokes the function immediately. Both processes accept positive
integer tick intervals.

The clock's `receive ... after` runs in a separate ticker process, so clock
commands are still handled while time passes. Ticks include a private reference
token and are only accepted when it matches the token created by that clock.
