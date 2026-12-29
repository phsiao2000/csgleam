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
      html.meta([attribute.charset("utf-8")]),
      html.meta([
        attribute.name("viewport"),
        attribute.content("width=device-width, initial-scale=1"),
      ]),
      html.title([], title),
      html.link([
        attribute.rel("stylesheet"),
        attribute.href("/static/pico.min.css"),
      ]),
    ]),
    html.body([], [
      html.header([attribute.class("container")], [
        html.nav([], [
          html.ul([], [
            html.li([], [html.strong([], [html.text("Gleam App")])]),
          ]),
          html.ul([], [
            html.li([], [html.a([attribute.href("/")], [html.text("Home")])]),
            html.li([], [
              html.a([attribute.href("/about")], [html.text("About")]),
            ]),
            html.li([], [
              html.a([attribute.href("/items")], [html.text("Items")]),
            ]),
            html.li([], [
              html.a([attribute.href("/debug/otp")], [html.text("OTP Debug")]),
            ]),
          ]),
        ]),
      ]),
      html.main([attribute.class("container")], content),
    ]),
  ])
}
