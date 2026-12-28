import gleam/erlang/process
import lustre/element
import lustre/element/html
import mist
import web/layout
import web/pages/about
import web/pages/home
import web/pages/items
import wisp.{type Request, type Response}
import wisp/wisp_mist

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
  let assert Ok(priv_dir) = wisp.priv_directory("app")
  use <- wisp.serve_static(req, under: "/static", from: priv_dir <> "/static")

  case wisp.path_segments(req) {
    [] -> home.page()
    ["about"] -> about.page()
    ["items"] -> items.page(req)
    _ ->
      layout.layout("Not Found", [
        html.h1([], [html.text("404 — Page Not Found")]),
      ])
      |> element.to_document_string
      |> wisp.html_response(404)
  }
}
