import gleam/io
import lustre/attribute
import lustre/element
import lustre/element/html

pub fn main() {
  let page =
    html.html([attribute.lang("en")], [
      html.head([], [
        html.title([], "Gleam + Lustre"),
      ]),
      html.body([], [
        html.h1([], [html.text("Hello from Lustre on iPad!")]),
        html.p([], [html.text("Rendered cleanly on the server.")]),
      ]),
    ])

  page
  |> element.to_document_string
  |> io.println
}
