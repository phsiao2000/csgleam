import gleam/http
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import lustre/attribute
import lustre/element/html
import web/layout
import web/task_store.{type Store, type Task}
import wisp.{type Request, type Response}

pub fn page(req: Request, store: Store) -> Response {
  case req.method {
    http.Get -> render_items(task_store.all(store), "")
    http.Post -> handle_submit(req, store)
    _ -> wisp.method_not_allowed([http.Get, http.Post])
  }
}

pub fn toggle(req: Request, store: Store, id: Int) -> Response {
  use <- wisp.require_method(req, http.Post)
  task_store.toggle(store, id)
  wisp.redirect("/items")
}

pub fn delete(req: Request, store: Store, id: Int) -> Response {
  use <- wisp.require_method(req, http.Post)
  task_store.delete(store, id)
  wisp.redirect("/items")
}

fn handle_submit(req: Request, store: Store) -> Response {
  use form <- wisp.require_form(req)

  let submitted_title =
    list.key_find(form.values, "title")
    |> result.unwrap("")
    |> string.trim

  case submitted_title {
    "" -> render_items(task_store.all(store), "Please enter a task title.")
    title -> {
      task_store.add(store, title)
      wisp.redirect("/items")
    }
  }
}

fn render_items(tasks: List(Task), error_message: String) -> Response {
  let task_elements =
    list.map(tasks, fn(task) {
      let id_str = int.to_string(task.id)
      let label_content = case task.done {
        True -> html.s([], [html.text(task.title)])
        False -> html.text(task.title)
      }

      html.li(
        [
          attribute.style("display", "flex"),
          attribute.style("align-items", "center"),
          attribute.style("justify-content", "space-between"),
          attribute.style("gap", "0.75rem"),
          attribute.style("padding", "0.5rem 0"),
        ],
        [
          html.span([], [label_content]),
          html.div(
            [
              attribute.style("display", "flex"),
              attribute.style("gap", "0.5rem"),
            ],
            [
              html.form(
                [
                  attribute.method("post"),
                  attribute.action("/items/" <> id_str <> "/toggle"),
                  attribute.style("margin", "0"),
                ],
                [
                  html.button(
                    [
                      attribute.type_("submit"),
                      attribute.class("secondary outline"),
                      attribute.style("padding", "0.25rem 0.6rem"),
                    ],
                    [
                      html.text(case task.done {
                        True -> "Undo"
                        False -> "Done"
                      }),
                    ],
                  ),
                ],
              ),
              html.form(
                [
                  attribute.method("post"),
                  attribute.action("/items/" <> id_str <> "/delete"),
                  attribute.style("margin", "0"),
                ],
                [
                  html.button(
                    [
                      attribute.type_("submit"),
                      attribute.class("contrast outline"),
                      attribute.style("padding", "0.25rem 0.6rem"),
                    ],
                    [html.text("Delete")],
                  ),
                ],
              ),
            ],
          ),
        ],
      )
    })

  let error_banner = case error_message {
    "" -> html.text("")
    msg ->
      html.p([attribute.style("color", "var(--pico-del-color)")], [
        html.strong([], [html.text(msg)]),
      ])
  }

  let list_section = case task_elements {
    [] -> html.p([], [html.em([], [html.text("No tasks yet. Add one above!")])])
    items ->
      html.ul(
        [
          attribute.style("list-style", "none"),
          attribute.style("padding-left", "0"),
          attribute.style("margin", "0"),
        ],
        items,
      )
  }

  layout.render_page("Items", [
    html.hgroup([], [
      html.h1([], [html.text("Task List")]),
      html.p([], [html.text("Backed by a live Gleam OTP Actor in memory.")]),
    ]),
    error_banner,
    html.form([attribute.method("post"), attribute.action("/items")], [
      html.fieldset([attribute.role("group")], [
        html.input([
          attribute.type_("text"),
          attribute.name("title"),
          attribute.placeholder("What needs to be done?"),
          attribute.required(True),
        ]),
        html.button([attribute.type_("submit")], [html.text("Add Task")]),
      ]),
    ]),
    html.article([], [
      html.header([], [html.strong([], [html.text("Current Tasks")])]),
      list_section,
    ]),
  ])
}
