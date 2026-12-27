import gleam/erlang/process
import gleam/list
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import mist
import wisp.{type Request, type Response}
import wisp/wisp_mist

// Define a custom Gleam type for structured items
pub type Task {
  Task(title: String, done: Bool)
}

pub fn main() {
  wisp.configure_logger()
  let secret_key_base = wisp.random_string(64)

  let assert Ok(_) =
    handle_request
    |> wisp_mist.handler(secret_key_base)
    |> mist.new
    |> mist.bind("0.0.0.0")
    |> mist.port(8000)
    |> mist.start

  process.sleep_forever()
}

fn handle_request(req: Request) -> Response {
  use <- wisp.log_request(req)

  case wisp.path_segments(req) {
    [] -> home_page()
    ["about"] -> about_page()
    ["items"] -> items_page()
    _ -> not_found_page()
  }
}

fn home_page() -> Response {
  render_page("Home", [
    html.h1([], [html.text("Home Page")]),
    html.p([], [html.text("Click 'Items' above to see dynamic lists in Lustre.")]),
  ])
}

fn about_page() -> Response {
  render_page("About", [
    html.h1([], [html.text("About")]),
    html.p([], [html.text("Built on an iPad using GitHub Codespaces.")]),
  ])
}

fn items_page() -> Response {
  let tasks = [
    Task(title: "Set up Gleam in Codespaces", done: True),
    Task(title: "Add Wisp + Mist routing", done: True),
    Task(title: "Render a dynamic list in Lustre", done: True),
    Task(title: "Handle HTML form submissions", done: False),
  ]

  // Transform each Task record into an <li> element using list.map
  let task_elements =
    list.map(tasks, fn(task) {
      let status = case task.done {
        True -> "[x] "
        False -> "[ ] "
      }
      html.li([], [html.text(status <> task.title)])
    })

  render_page("Items", [
    html.h1([], [html.text("Dynamic Task List")]),
    // Pass the mapped list directly as the children of <ul>
    html.ul([], task_elements),
  ])
}

fn not_found_page() -> Response {
  layout("Not Found", [
    html.h1([], [html.text("404 — Page Not Found")]),
  ])
  |> element.to_document_string
  |> wisp.html_response(404)
}

fn render_page(title: String, content: List(Element(Nil))) -> Response {
  layout(title, content)
  |> element.to_document_string
  |> wisp.html_response(200)
}

fn layout(title: String, content: List(Element(Nil))) -> Element(Nil) {
  html.html([attribute.lang("en")], [
    html.head([], [
      html.title([], title),
    ]),
    html.body([], [
      html.nav([], [
        html.a([attribute.href("/")], [html.text("Home")]),
        html.text(" | "),
        html.a([attribute.href("/about")], [html.text("About")]),
        html.text(" | "),
        html.a([attribute.href("/items")], [html.text("Items")]),
      ]),
      html.hr([]),
      ..content
    ]),
  ])
}
