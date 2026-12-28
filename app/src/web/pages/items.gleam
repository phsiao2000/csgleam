import gleam/http
import gleam/list
import gleam/result
import gleam/string
import lustre/attribute
import lustre/element/html
import web/layout
import wisp.{type Request, type Response}

pub type Task {
  Task(title: String, done: Bool)
}

const initial_tasks = [
  Task(title: "Set up Gleam in Codespaces", done: True),
  Task(title: "Add Wisp + Mist routing", done: True),
  Task(title: "Handle HTML form POST requests", done: False),
]

pub fn page(req: Request) -> Response {
  case req.method {
    http.Get ->
      render_items(
        initial_tasks,
        "",
        "GET /items (no form body)",
      )
    http.Post -> handle_submit(req)
    _ -> wisp.method_not_allowed([http.Get, http.Post])
  }
}

fn handle_submit(req: Request) -> Response {
  use form <- wisp.require_form(req)

  let submitted_title =
    list.key_find(form.values, "title")
    |> result.unwrap("")
    |> string.trim

  let debug_info =
    "POST /items | Parsed form.values = " <> string.inspect(form.values)

  case submitted_title {
    "" -> render_items(initial_tasks, "Please enter a task title.", debug_info)
    title -> {
      let updated_tasks = list.append(initial_tasks, [Task(title:, done: False)])
      render_items(updated_tasks, "Added: " <> title, debug_info)
    }
  }
}

fn render_items(
  tasks: List(Task),
  message: String,
  request_debug: String,
) -> Response {
  let task_elements =
    list.map(tasks, fn(task) {
      let status = case task.done {
        True -> "[x] "
        False -> "[ ] "
      }
      html.li([], [html.text(status <> task.title)])
    })

  let banner = case message {
    "" -> html.text("")
    text -> html.p([], [html.strong([], [html.text(text)])])
  }

  layout.render_page("Items", [
    html.h1([], [html.text("Dynamic Task List")]),
    banner,
    html.form([attribute.method("post"), attribute.action("/items")], [
      html.input([
        attribute.type_("text"),
        attribute.name("title"),
        attribute.placeholder("New task..."),
        attribute.required(True),
      ]),
      html.button([attribute.type_("submit")], [html.text("Add Task")]),
    ]),
    html.ul([], task_elements),
    html.hr([]),
    html.p([], [
      html.strong([], [html.text("Last Request: ")]),
      html.code([], [html.text(request_debug)]),
    ]),
  ])
}
