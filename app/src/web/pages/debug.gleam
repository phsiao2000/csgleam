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
    html.script([], live_update_script()),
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

fn live_update_script() -> String {
  "
const namespace = 'http://www.w3.org/2000/svg';
const graphElement = document.getElementById('otp-graph');
const streamStatus = document.getElementById('stream-status');
const graphStatus = document.getElementById('graph-status');
const source = new EventSource('/debug/otp/stream');

function renderGraph(stats) {
  const activity = new Map();
  stats.message_edges.forEach((edge) => {
    activity.set(edge.from, (activity.get(edge.from) || 0) + edge.count);
    activity.set(edge.to, (activity.get(edge.to) || 0) + edge.count);
  });
  const activityFor = (process) => Math.max(
    activity.get(process.pid) || 0,
    activity.get(process.registered_name) || 0
  );
  const processes = stats.processes
    .filter((process) => activityFor(process) > 0)
    .sort((a, b) => activityFor(b) - activityFor(a) || a.pid.localeCompare(b.pid))
    .slice(0, 20);
  if (processes.length === 0) {
    graphElement.replaceChildren();
    graphStatus.textContent = 'No message activity in the last 2 seconds';
    return;
  }

  const byReference = new Map();
  processes.forEach((process, index) => {
    byReference.set(process.pid, index);
    if (process.registered_name) byReference.set(process.registered_name, index);
  });

  const parents = processes.map((process) => byReference.get(process.parent));
  const depths = new Array(processes.length);
  function processDepth(index, path = new Set()) {
    if (depths[index] !== undefined) return depths[index];
    if (path.has(index)) return 0;
    const parent = parents[index];
    if (parent === undefined || parent === index) {
      depths[index] = 0;
      return 0;
    }
    path.add(index);
    const depth = processDepth(parent, path) + 1;
    path.delete(index);
    depths[index] = depth;
    return depth;
  }
  processes.forEach((_, index) => processDepth(index));

  const levels = new Map();
  processes.forEach((_, index) => {
    const depth = depths[index];
    if (!levels.has(depth)) levels.set(depth, []);
    levels.get(depth).push(index);
  });
  const columns = 5;
  const nodeWidth = 210;
  const nodeHeight = 54;
  const horizontalGap = 34;
  const verticalGap = 90;
  const levelGap = 52;
  const width = columns * (nodeWidth + horizontalGap) + 20;
  const positions = new Array(processes.length);
  let yOffset = 20;
  for (const [depth, indices] of [...levels.entries()].sort((a, b) => a[0] - b[0])) {
    indices.forEach((index, rank) => {
      positions[index] = {
        x: 10 + (rank % columns) * (nodeWidth + horizontalGap),
        y: yOffset + Math.floor(rank / columns) * verticalGap,
      };
    });
    yOffset += Math.ceil(indices.length / columns) * verticalGap + levelGap;
  }

  const svg = document.createElementNS(namespace, 'svg');
  svg.setAttribute('viewBox', `0 0 ${width} ${yOffset}`);
  svg.setAttribute('role', 'img');
  svg.setAttribute('aria-label', 'Top-down OTP process hierarchy and recent message flows');
  svg.style.width = `${width}px`;

  const defs = document.createElementNS(namespace, 'defs');
  [['parent-arrow', '#64748b'], ['message-arrow', '#d35435']].forEach(([id, color]) => {
    const marker = document.createElementNS(namespace, 'marker');
    marker.setAttribute('id', id);
    marker.setAttribute('viewBox', '0 0 10 10');
    marker.setAttribute('refX', '9');
    marker.setAttribute('refY', '5');
    marker.setAttribute('markerWidth', '6');
    marker.setAttribute('markerHeight', '6');
    marker.setAttribute('orient', 'auto');
    const arrow = document.createElementNS(namespace, 'path');
    arrow.setAttribute('d', 'M 0 0 L 10 5 L 0 10 z');
    arrow.setAttribute('fill', color);
    marker.appendChild(arrow);
    defs.appendChild(marker);
  });
  svg.appendChild(defs);

  function addEdge(fromIndex, toIndex, messageCount) {
    if (fromIndex === undefined || toIndex === undefined || fromIndex === toIndex) return;
    const from = positions[fromIndex];
    const to = positions[toIndex];
    const fromX = from.x + nodeWidth / 2;
    const fromY = from.y + nodeHeight / 2;
    const toX = to.x + nodeWidth / 2;
    const toY = to.y + nodeHeight / 2;
    const dx = toX - fromX;
    const dy = toY - fromY;
    const scale = 1 / Math.max(Math.abs(dx) / (nodeWidth / 2), Math.abs(dy) / (nodeHeight / 2));
    const edge = document.createElementNS(namespace, 'line');
    edge.setAttribute('x1', String(fromX + dx * scale));
    edge.setAttribute('y1', String(fromY + dy * scale));
    edge.setAttribute('x2', String(toX - dx * scale));
    edge.setAttribute('y2', String(toY - dy * scale));
    const isMessage = messageCount !== undefined;
    edge.setAttribute('stroke', isMessage ? '#d35435' : '#64748b');
    edge.setAttribute('stroke-width', isMessage ? '2' : '1.5');
    edge.setAttribute('marker-end', `url(#${isMessage ? 'message-arrow' : 'parent-arrow'})`);
    if (isMessage) edge.setAttribute('stroke-dasharray', '6 4');
    svg.appendChild(edge);

    if (isMessage) {
      const label = document.createElementNS(namespace, 'text');
      label.setAttribute('x', String((fromX + toX) / 2));
      label.setAttribute('y', String((fromY + toY) / 2 - 4));
      label.setAttribute('fill', '#a8432d');
      label.setAttribute('font-size', '12');
      label.textContent = `msg x${messageCount}`;
      svg.appendChild(label);
    }
  }

  let parentEdgeCount = 0;
  parents.forEach((parent, index) => {
    if (parent !== undefined && parent !== index) {
      addEdge(parent, index, undefined);
      parentEdgeCount += 1;
    }
  });
  const visibleReferences = new Set(byReference.keys());
  const visibleMessageEdges = stats.message_edges.filter((edge) =>
    visibleReferences.has(edge.from) && visibleReferences.has(edge.to)
  );
  visibleMessageEdges.forEach((edge) => {
    addEdge(byReference.get(edge.from), byReference.get(edge.to), edge.count);
  });

  processes.forEach((process, index) => {
    const { x, y } = positions[index];
    const group = document.createElementNS(namespace, 'g');
    const title = document.createElementNS(namespace, 'title');
    title.textContent = `${process.registered_name || process.current_function} ${process.pid}`;
    group.appendChild(title);

    const box = document.createElementNS(namespace, 'rect');
    box.setAttribute('x', String(x));
    box.setAttribute('y', String(y));
    box.setAttribute('width', String(nodeWidth));
    box.setAttribute('height', String(nodeHeight));
    box.setAttribute('rx', '6');
    box.setAttribute('fill', '#fff');
    box.setAttribute('stroke', '#41546b');
    box.setAttribute('stroke-width', '1.5');
    group.appendChild(box);

    const name = document.createElementNS(namespace, 'text');
    name.setAttribute('x', String(x + 10));
    name.setAttribute('y', String(y + 21));
    name.setAttribute('fill', '#172b3a');
    name.setAttribute('font-size', '12');
    const processName = process.registered_name || process.current_function || process.pid;
    name.textContent = `${processName.slice(0, 23)} · ${activityFor(process)} msgs`;
    group.appendChild(name);

    const pid = document.createElementNS(namespace, 'text');
    pid.setAttribute('x', String(x + 10));
    pid.setAttribute('y', String(y + 41));
    pid.setAttribute('fill', '#64748b');
    pid.setAttribute('font-size', '10');
    pid.textContent = process.pid;
    group.appendChild(pid);
    svg.appendChild(group);
  });

  graphElement.replaceChildren(svg);
  graphStatus.textContent = `Showing ${processes.length} active processes · ${parentEdgeCount} parent links · ${visibleMessageEdges.length} message flows`;
}

source.addEventListener('beam_tick', (event) => {
  try {
    const stats = JSON.parse(event.data);
    document.getElementById('process-count').textContent = stats.process_count.toLocaleString();
    document.getElementById('total-memory').textContent = `${stats.total_memory_mb.toLocaleString()} MB`;
    document.getElementById('process-memory').textContent = `${stats.processes_memory_mb.toLocaleString()} MB`;
    document.getElementById('ets-memory').textContent = `${stats.ets_memory_mb.toLocaleString()} MB`;
    document.getElementById('ets-count').textContent = stats.ets_count.toLocaleString();
    streamStatus.textContent = 'Live';
    renderGraph(stats);
  } catch (error) {
    console.error('Could not update the OTP dashboard', error);
    graphStatus.textContent = `Could not update graph: ${String(error)}`;
  }
});

source.addEventListener('error', () => {
  streamStatus.textContent = 'Stream disconnected; reconnecting…';
});
"
}
