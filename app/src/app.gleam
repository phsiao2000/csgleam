import gleam/erlang/process
import gleam/int
import lustre/element
import lustre/element/html
import mist
import web/layout
import web/pages/about
import web/pages/home
import web/pages/items
import web/task_store.{type Store}
import wisp.{type Request, type Response}
import wisp/wisp_mist

pub fn main() {
  wisp.configure_logger()
  let secret_key_base = wisp.random_string(64)
  let assert Ok(store) = task_store.start()

  let assert Ok(_) =
    handle_request(_, store)
    |> wisp_mist.handler(secret_key_base)
    |> mist.new
    |> mist.bind("0.0.0.0")
    |> mist.port(8000)
    |> mist.start

  process.sleep_forever()
}

fn handle_request(req: Request, store: Store) -> Response {
  use <- wisp.log_request(req)
  let assert Ok(priv_dir) = wisp.priv_directory("app")
  use <- wisp.serve_static(req, under: "/static", from: priv_dir <> "/static")

  case wisp.path_segments(req) {
    [] -> home.page()
    ["about"] -> about.page()
    ["items"] -> items.page(req, store)
    ["items", id_str, "toggle"] -> {
      case int.parse(id_str) {
        Ok(id) -> items.toggle(req, store, id)
        Error(_) -> wisp.bad_request("Invalid task ID")
      }
    }
    ["items", id_str, "delete"] -> {
      case int.parse(id_str) {
        Ok(id) -> items.delete(req, store, id)
        Error(_) -> wisp.bad_request("Invalid task ID")
      }
    }
    _ ->
      layout.layout("Not Found", [
        html.h1([], [html.text("404 — Page Not Found")]),
      ])
      |> element.to_document_string
      |> wisp.html_response(404)
  }
}
