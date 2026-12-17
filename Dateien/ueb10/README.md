# Exercise 10

Compile and start Erlang:

```bash
cd Dateien/ueb10
erlc -pa ../ueb08 ex10.erl
erl -pa ../ueb08 -pa .
```


After starting `erl` (interactive) from the ueb10 directory:

```erlang
code:add_patha("../ueb08").
c(ex10).
ex10:cristian_demo().
```

## Cristian algorithm

```erlang
ex10:start().
```

This starts one time server and three Cristian clients with different clock
frequencies. Individual processes can be controlled with:

```erlang
{Server, [C1, C2, C3]} = ex10:cristian_demo(),
Server ! show,
C1 ! adjust,
C1 ! show,
ex10:self_adjust(C1, 1000),
% Stop automatic adjustment:
C1 ! stop_self_adjust.
```

## Berkeley algorithm

```erlang
{Daemon, Clients} = ex10:berkeley_demo(),
Daemon ! synchronize,
lists:foreach(fun(Client) -> Client ! show end, Clients).
```
