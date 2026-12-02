-module(ex7).
-export([convert/2, maxitem/1, diff/3, test/0]).

%% 1a) Umrechnung cm <-> inch. Jede Einheit ist eine eigene Klausel (Pattern Matching).
%% Fuer andere Einheiten (z.B. miles) passt keine Klausel -> Fehler function_clause.
convert(Amount, inch) ->
    {cm, Amount * 2.54};
convert(Amount, cm) ->
    {inch, Amount / 2.54}.

%% 1b) Groesstes Element einer Liste. Leere Liste -> 0.
%% Der Kopf der Liste ist das erste "aktuelle Maximum".
maxitem([]) ->
    0;
maxitem([Head | Tail]) ->
    maxitem(Tail, Head).

%% Hilfsfunktion maxitem/2: Restliste und aktuelles Maximum.
%% 1c) Jeder Rekursionsschritt wird mit io:format ausgegeben.
maxitem([], Max) ->
    io:format("Liste leer -> Ergebnis: ~p~n", [Max]),
    Max;
maxitem([Head | Tail], Max) ->
    NewMax = erlang:max(Head, Max),
    io:format("Element ~p, Rest ~p, bisheriges Maximum ~p -> neues Maximum ~p~n",
              [Head, Tail, Max, NewMax]),
    maxitem(Tail, NewMax).

%% 1d) Numerische Ableitung mit dem zentralen Differenzenquotienten.
diff(F, X, H) ->
    (F(X + H) - F(X - H)) / (2 * H).

%% Pruefung aus der Aufgabe: f(x) = 2x^3 - 12x + 3, f'(3) = 42 (h = 1.0e-10).
test() ->
    F = fun(X) -> 2 * X * X * X - 12 * X + 3 end,
    io:format("convert(10, inch)  = ~p~n", [convert(10, inch)]),
    io:format("convert(100, cm)   = ~p~n", [convert(100, cm)]),
    io:format("maxitem([])        = ~p~n", [maxitem([])]),
    io:format("maxitem([-2,-3])   = ~p~n", [maxitem([-2, -3])]),
    io:format("maxitem([1,2,3,1]) = ~p~n", [maxitem([1, 2, 3, 1])]),
    io:format("diff(F, 3, 1.0e-10) = ~p~n", [diff(F, 3, 1.0e-10)]),
    ok.
