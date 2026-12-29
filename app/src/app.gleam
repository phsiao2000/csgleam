import gleam/erlang/process
import gleam/http.{Get}
import gleam/http/request.{type Request as HttpRequest}
import gleam/http/response
import gleam/int
import lustre/element
import lustre/element/html
import mist
import web/beam_stats
import web/layout
import web/pages/about
import web/pages/debug
import web/pages/home
import web/pages/items
import web/task_store.{type Store}
import wisp.{type Request, type Response}
import wisp/wisp_mist

pub fn main() {
  wisp.configure_logger()
  let secret_key_base = wisp.random_string(64)
  beam_stats.start_tracer()
  let assert Ok(store) = task_store.start()
    as "Could not initialize the task store"
  let wisp_handler =
    handle_request(_, store)
    |> wisp_mist.handler(secret_key_base)

  let assert Ok(_) =
    fn(request: HttpRequest(mist.Connection)) -> response.Response(
      mist.ResponseData,
    ) {
      case request.method, request.path {
        Get, "/debug/otp/stream" ->
          mist.server_sent_events(
            request,
            response.new(200),
            debug.start_stream,
            debug.stream_loop,
          )
        _, _ -> wisp_handler(request)
      }
    }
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
    ["debug", "otp"] -> debug.page()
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
