import gleam/erlang/process
import gleam/otp/actor
import gleam/string_tree
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import mist
import web/beam_stats
import web/layout
import wisp.{type Response}

pub type Tick {
  Tick
}

pub fn page() -> Response {
  layout.render_page("OTP Debug", [
    html.hgroup([], [
      html.h1([], [html.text("OTP Debug")]),
      html.p([], [
        html.text(
          "Process hierarchy and message flows, refreshed every 400 ms.",
        ),
      ]),
    ]),
    html.div([attribute.class("grid")], [
      metric_card("Processes", "process-count"),
      metric_card("Total memory", "total-memory"),
      metric_card("Process memory", "process-memory"),
      metric_card("ETS memory", "ets-memory"),
      metric_card("ETS tables", "ets-count"),
    ]),
    html.article([], [
      html.header([], [
        html.strong([], [html.text("Live OTP process graph")]),
      ]),
      html.p([], [
        html.text(
          "Showing processes involved in messages from the last 2 seconds; solid arrows show parent links and dashed arrows show message flows.",
        ),
      ]),
      html.p([attribute.id("stream-status")], [
        html.text("Connecting to live statistics…"),
      ]),
      html.p([attribute.id("graph-status")], [
        html.text("Waiting for process data…"),
      ]),
      html.div(
        [
          attribute.id("otp-graph"),
          attribute.style("overflow", "auto"),
          attribute.style("min-height", "24rem"),
        ],
        [html.text("Waiting for the first process snapshot…")],
      ),
    ]),
    html.script(
      [attribute.type_("module"), attribute.src("/static/otp_debug.js")],
      "",
    ),
  ])
}

pub fn start_stream(subject: process.Subject(Tick)) -> process.Subject(Tick) {
  beam_stats.exclude_process(process.self())
  let _ = process.send_after(subject, 400, Tick)
  subject
}

pub fn stream_loop(
  subject: process.Subject(Tick),
  message: Tick,
  connection: mist.SSEConnection,
) -> actor.Next(process.Subject(Tick), Tick) {
  case message {
    Tick -> {
      let event =
        beam_stats.to_json()
        |> string_tree.from_string
        |> mist.event
        |> mist.event_name("beam_tick")

      case mist.send_event(connection, event) {
        Ok(Nil) -> {
          let _ = process.send_after(subject, 400, Tick)
          actor.continue(subject)
        }
        Error(Nil) -> actor.stop()
      }
    }
  }
}

fn metric_card(label: String, id: String) -> Element(Nil) {
  html.article([], [
    html.header([], [html.strong([], [html.text(label)])]),
    html.p([attribute.id(id)], [html.text("—")]),
  ])
}
