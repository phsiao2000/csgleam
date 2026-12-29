-module(beam_introspect).
-export([start_tracer/0, exclude_process/1, process_hierarchy/0, message_edges/0]).

-define(TRACER, beam_introspect_collector).
-define(WINDOW_MS, 2000).
-define(MAX_EVENTS, 5000).

start_tracer() ->
    case whereis(?TRACER) of
        undefined ->
            Pid = spawn(fun() -> collector_loop([], #{}) end),
            true = register(?TRACER, Pid),
            _ = erlang:trace(all, true, [send, set_on_spawn, {tracer, Pid}]),
            _ = erlang:trace(Pid, false, [send]),
            nil;
        _Pid ->
            nil
    end.

exclude_process(Pid) when is_pid(Pid) ->
    case whereis(?TRACER) of
        undefined ->
            erlang:error(tracer_not_started);
        Collector ->
            Collector ! {exclude, Pid},
            _ = erlang:trace(Pid, false, [send]),
            nil
    end.

process_hierarchy() ->
    [snapshot(Pid, Info) ||
        Pid <- processes(),
        Info <- [process_info(Pid, [registered_name, current_function, initial_call, links, dictionary])],
        is_list(Info)].

snapshot(Pid, Info) ->
    RegisteredName = optional_name(proplists:get_value(registered_name, Info, undefined)),
    CurrentFunction = proplists:get_value(current_function, Info, undefined),
    InitialCall = proplists:get_value(initial_call, Info, undefined),
    Function = function_name(CurrentFunction, InitialCall),
    Links = [endpoint(Link) || Link <- proplists:get_value(links, Info, [])],
    Dictionary = proplists:get_value(dictionary, Info, []),
    Ancestors = [endpoint(Ancestor) || Ancestor <- proplists:get_value('$ancestors', Dictionary, [])],
    Parent = case proplists:get_value('$ancestors', Dictionary, []) of
        [Ancestor | _] -> optional_endpoint(Ancestor);
        [] -> <<>>
    end,
    {pid_text(Pid), RegisteredName, Function, Links, Ancestors, Parent}.

optional_name(Name) when is_atom(Name), Name =/= undefined ->
    atom_to_binary(Name, utf8);
optional_name(_) ->
    <<>>.

optional_endpoint(Value) when is_pid(Value); is_atom(Value) ->
    endpoint(Value);
optional_endpoint(_) ->
    <<>>.

function_name({Module, Function, Arity}, _InitialCall)
        when is_atom(Module), is_atom(Function), is_integer(Arity) ->
    format_function(Module, Function, Arity);
function_name(_CurrentFunction, {Module, Function, Arity})
        when is_atom(Module), is_atom(Function), is_integer(Arity) ->
    format_function(Module, Function, Arity);
function_name(_, _) ->
    <<"unknown">>.

format_function(Module, Function, Arity) ->
    iolist_to_binary(io_lib:format("~s:~s/~B", [atom_to_list(Module), atom_to_list(Function), Arity])).

endpoint(Pid) when is_pid(Pid) ->
    pid_text(Pid);
endpoint(Name) when is_atom(Name) ->
    atom_to_binary(Name, utf8);
endpoint(Port) when is_port(Port) ->
    iolist_to_binary(io_lib:format("~p", [Port]));
endpoint(Other) ->
    iolist_to_binary(io_lib:format("~p", [Other])).

pid_text(Pid) ->
    list_to_binary(pid_to_list(Pid)).

message_edges() ->
    case whereis(?TRACER) of
        undefined ->
            [];
        Collector ->
            Ref = make_ref(),
            Collector ! {snapshot, self(), Ref},
            receive
                {snapshot, Ref, Edges} -> Edges
            end
    end.

collector_loop(Events, Ignored) ->
    receive
        {trace, From, send, _Message, To} ->
            Now = erlang:monotonic_time(millisecond),
            case ignored(From, To, Ignored) of
                true ->
                    collector_loop(prune(Events, Now), Ignored);
                false ->
                    Edge = {Now, endpoint(From), endpoint(To)},
                    collector_loop(lists:sublist([Edge | prune(Events, Now)], ?MAX_EVENTS), Ignored)
            end;
        {exclude, Pid} ->
            collector_loop(Events, Ignored#{Pid => true});
        {snapshot, ReplyTo, Ref} ->
            Now = erlang:monotonic_time(millisecond),
            ReplyTo ! {snapshot, Ref, aggregate(prune(Events, Now))},
            collector_loop(prune(Events, Now), Ignored);
        _Other ->
            collector_loop(Events, Ignored)
    end.

ignored(From, To, Ignored) ->
    Tracer = whereis(?TRACER),
    From =:= Tracer orelse
        To =:= Tracer orelse
        maps:is_key(From, Ignored) orelse
        maps:is_key(To, Ignored).

prune(Events, Now) ->
    [Event || {Timestamp, _, _} = Event <- Events, Now - Timestamp =< ?WINDOW_MS].

aggregate(Events) ->
    Counts = lists:foldl(
        fun({_, From, To}, Acc) ->
            Key = {From, To},
            maps:put(Key, maps:get(Key, Acc, 0) + 1, Acc)
        end,
        #{},
        Events
    ),
    lists:sort([{From, To, Count} || {{From, To}, Count} <- maps:to_list(Counts)]).
