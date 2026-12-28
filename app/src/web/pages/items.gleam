import gleam/list
import lustre/element/html
import web/layout
import wisp.{type Response}

pub type Task {
  Task(title: String, done: Bool)
}

pub fn page() -> Response {
  let tasks = [
    Task(title: "Set up Gleam in Codespaces", done: True),
    Task(title: "Add Wisp + Mist routing", done: True),
    Task(title: "Split pages into separate modules", done: True),
    Task(title: "Handle HTML form submissions", done: False),
  ]

  let task_elements =
    list.map(tasks, fn(task) {
      let status = case task.done {
        True -> "[x] "
        False -> "[ ] "
      }
      html.li([], [html.text(status <> task.title)])
    })

  layout.render_page("Items", [
    html.h1([], [html.text("Dynamic Task List")]),
    html.ul([], task_elements),
  ])
}
