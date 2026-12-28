import lustre/element/html
import web/layout
import wisp.{type Response}

pub fn page() -> Response {
  layout.render_page("Home", [
    html.h1([], [html.text("Home Page")]),
    html.p([], [html.text("Welcome to your modular Gleam + Lustre app.")]),
  ])
}
