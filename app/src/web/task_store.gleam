import gleam/erlang/process.{type Subject}
import gleam/list
import gleam/otp/actor

pub type Task {
  Task(id: Int, title: String, done: Bool)
}

type State {
  State(next_id: Int, tasks: List(Task))
}

pub opaque type Message {
  GetAll(reply: Subject(List(Task)))
  Add(title: String)
  Toggle(id: Int)
  Delete(id: Int)
}

pub type Store =
  Subject(Message)

pub fn start() -> Result(Store, actor.StartError) {
  let initial_state =
    State(next_id: 4, tasks: [
      Task(id: 1, title: "Set up Gleam in Codespaces", done: True),
      Task(id: 2, title: "Add Wisp + Mist routing", done: True),
      Task(id: 3, title: "Store tasks in an OTP Actor", done: False),
    ])

  case
    actor.new(initial_state)
    |> actor.on_message(handle_message)
    |> actor.start
  {
    Ok(started) -> Ok(started.data)
    Error(err) -> Error(err)
  }
}

pub fn all(store: Store) -> List(Task) {
  actor.call(store, waiting: 100, sending: GetAll)
}

pub fn add(store: Store, title: String) -> Nil {
  actor.send(store, Add(title))
}

pub fn toggle(store: Store, id: Int) -> Nil {
  actor.send(store, Toggle(id))
}

pub fn delete(store: Store, id: Int) -> Nil {
  actor.send(store, Delete(id))
}

fn handle_message(state: State, message: Message) -> actor.Next(State, Message) {
  case message {
    GetAll(reply) -> {
      actor.send(reply, state.tasks)
      actor.continue(state)
    }
    Add(title) -> {
      let new_task = Task(id: state.next_id, title:, done: False)
      let updated =
        State(
          next_id: state.next_id + 1,
          tasks: list.append(state.tasks, [new_task]),
        )
      actor.continue(updated)
    }
    Toggle(id) -> {
      let tasks =
        list.map(state.tasks, fn(task) {
          case task.id == id {
            True -> Task(..task, done: !task.done)
            False -> task
          }
        })
      actor.continue(State(..state, tasks:))
    }
    Delete(id) -> {
      let tasks = list.filter(state.tasks, fn(task) { task.id != id })
      actor.continue(State(..state, tasks:))
    }
  }
}
