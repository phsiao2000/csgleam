import gleam/dynamic.{type Dynamic}
import gleam/erlang/atom
import gleam/erlang/process.{type Pid}
import gleam/json
import gleam/list

pub type ProcessInfo =
  #(String, String, String, List(String), List(String), String)

pub type MessageEdge =
  #(String, String, Int)

pub fn start_tracer() -> Nil {
  start_tracer_ffi()
}

pub fn exclude_process(pid: Pid) -> Nil {
  exclude_process_ffi(pid)
}

pub fn to_json() -> String {
  let processes = process_hierarchy()
  let message_edges = message_edges()

  json.object([
    #("process_count", json.int(system_info(existing_atom("process_count")))),
    #(
      "total_memory_mb",
      json.int(erlang_memory(existing_atom("total")) / 1024 / 1024),
    ),
    #(
      "processes_memory_mb",
      json.int(erlang_memory(existing_atom("processes")) / 1024 / 1024),
    ),
    #(
      "ets_memory_mb",
      json.int(erlang_memory(existing_atom("ets")) / 1024 / 1024),
    ),
    #("ets_count", json.int(ets_all() |> list.length)),
    #("processes", json.array(processes, process_json)),
    #("message_edges", json.array(message_edges, message_edge_json)),
  ])
  |> json.to_string
}

fn process_json(process: ProcessInfo) -> json.Json {
  let #(pid, registered_name, current_function, links, ancestors, parent) =
    process

  json.object([
    #("pid", json.string(pid)),
    #("registered_name", json.string(registered_name)),
    #("current_function", json.string(current_function)),
    #("links", json.array(links, json.string)),
    #("ancestors", json.array(ancestors, json.string)),
    #("parent", json.string(parent)),
  ])
}

fn message_edge_json(edge: MessageEdge) -> json.Json {
  let #(sender, receiver, count) = edge
  json.object([
    #("from", json.string(sender)),
    #("to", json.string(receiver)),
    #("count", json.int(count)),
  ])
}

fn existing_atom(name: String) -> atom.Atom {
  let assert Ok(value) = atom.get(name)
  value
}

@external(erlang, "erlang", "system_info")
fn system_info(item: atom.Atom) -> Int

@external(erlang, "erlang", "memory")
fn erlang_memory(item: atom.Atom) -> Int

@external(erlang, "ets", "all")
fn ets_all() -> List(Dynamic)

@external(erlang, "beam_introspect", "start_tracer")
fn start_tracer_ffi() -> Nil

@external(erlang, "beam_introspect", "exclude_process")
fn exclude_process_ffi(pid: Pid) -> Nil

@external(erlang, "beam_introspect", "process_hierarchy")
fn process_hierarchy() -> List(ProcessInfo)

@external(erlang, "beam_introspect", "message_edges")
fn message_edges() -> List(MessageEdge)
