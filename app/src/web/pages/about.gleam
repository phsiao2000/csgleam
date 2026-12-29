import lustre/element/html
import web/layout
import wisp.{type Response}

pub fn page() -> Response {
  layout.render_page("About", [
    html.h1([], [html.text("About")]),
    html.p([], [
      html.text(
        "Built on an 13\" M5 iPad (w/Magic Keyboard) using GitHub Codespaces.",
      ),
    ]),
    html.p([], [html.text("Using picoCSS and PostgreSQL")]),
  ])
}
