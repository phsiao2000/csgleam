import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import wisp.{type Response}

pub fn render_page(title: String, content: List(Element(Nil))) -> Response {
  layout(title, content)
  |> element.to_document_string
  |> wisp.html_response(200)
}

pub fn layout(title: String, content: List(Element(Nil))) -> Element(Nil) {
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
