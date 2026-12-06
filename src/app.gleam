//// Animator -- an application for program-generated drawings.

import builtins
import data
import drawing
import editor
import errors
import gleam/float
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import lustre
import lustre/attribute as attr
import lustre/effect.{type Effect}
import lustre/element.{type Element}
import lustre/element/html
import lustre/element/keyed
import lustre/event
import parser
import orbit
import render
import shape.{type Path}

/// Your app's public address, once you've deployed it in Problem 13, such as
/// "https://your-username.github.io/animator/".
/// Intended GitHub Pages address; verify after the first manual deployment.
pub const public_url = "https://altr1643.github.io/animator/"

/// Set to True if you would like your app's URL included in the course gallery.
pub const include_app_in_gallery = False

/// A link to your video from Problem 14, which anyone with the link can watch.
pub const video_url = ""

/// Set to True if you would like your video included in the course gallery.
pub const include_video_in_gallery = False

const default_code = "fn draw(shape_slider: Int) -> List(Path) {\n  [Path(Line(Point(0, 0), Point(100, 100)), 0, 10, 2)]\n}\n"

// ── Model ──────────────────────────────────────────────────────────────────────

pub type Model {
  Model(
    // The code in the editor.
    source: String,
    // Whether the code editor is shown.
    code_open: Bool,
    output: String,
    shape_slider: Int,
    speed: Float,
    library: data.Library,
    editor_generation: Int,
    select_generation: Int,
  )
}

pub type Msg {
  SetCode(String)
  EditorChanged(Int, String)
  SetShape(String)
  SetSpeed(String)
  SelectDrawing(String)
  ResetClock
  OpenOrbit

  // Layout controls
  ToggleCode
}

// ── Init ───────────────────────────────────────────────────────────────────────

pub fn init(_flags: Nil) -> #(Model, Effect(Msg)) {
  let library = data.load()
  let source = data.source(library)
  let model = Model(source, True, "", 10, 1.0, library, 0, 0)
  let #(model, draw_effect) = redraw(model, True)
  #(
    model,
    effect.batch([
      editor.mount(source, fn(text) { EditorChanged(0, text) }),
      draw_effect,
      effect.from(fn(_) {
        render.set_speed(1.0)
        data.save(library)
      }),
    ]),
  )
}

// Parse and evaluate a draw function at the given shape-slider value, returning
// the rendered paths on success, or a human-readable message on failure.
fn run_source(shape_slider: Int, source: String) -> Result(List(Path), String) {
  case parser.parse_program(source, builtins.global_frame()) {
    Error(msg) -> Error(msg)
    Ok(program) ->
      drawing.try_draw(shape_slider, program)
      // Convert Error(EvalError) to Error(String) with a useful error message.
      |> result.map_error(errors.error_message)
  }
}

// ── Update ─────────────────────────────────────────────────────────────────────

// The canvas owns its clock. Only editing or opening code resets it;
// shape changes preserve the current playback position.
fn redraw(model: Model, reset: Bool) -> #(Model, Effect(Msg)) {
  let #(paths, message) = case run_source(model.shape_slider, model.source) {
    Ok(paths) -> #(list.map(paths, fn(path) {
      render.render_path(path, "#89ddff")
    }), "")
    Error(message) -> #([], message)
  }
  #(
    Model(..model, output: message),
    effect.from(fn(_) {
      render.set_drawing(paths)
      case reset {
        True -> render.reset_clock()
        False -> Nil
      }
    }),
  )
}

fn edit_code(model: Model, text: String) -> #(Model, Effect(Msg)) {
  let library = data.edit(model.library, text)
  let #(model, draw_effect) = redraw(
    Model(..model, source: text, library: library), True,
  )
  #(model, effect.batch([draw_effect, effect.from(fn(_) { data.save(library) })]))
}

fn open_drawing(model: Model, library: data.Library) -> #(Model, Effect(Msg)) {
  let source = data.source(library)
  let generation = model.editor_generation + 1
  let #(model, draw_effect) = redraw(Model(..model,
    library: library, source: source, editor_generation: generation,
    select_generation: model.select_generation + 1,
  ), True)
  #(model, effect.batch([
    editor.mount(source, fn(text) { EditorChanged(generation, text) }),
    draw_effect,
    effect.from(fn(_) { data.save(library) }),
  ]))
}

pub fn update(model: Model, msg: Msg) -> #(Model, Effect(Msg)) {
  case msg {
    ToggleCode -> #(Model(..model, code_open: !model.code_open), effect.none())
    SetCode(text) -> edit_code(model, text)
    EditorChanged(generation, text) -> case generation == model.editor_generation {
      True -> edit_code(model, text)
      False -> #(model, effect.none())
    }
    SetShape(value) -> case int.parse(value) {
      Ok(n) -> redraw(Model(..model, shape_slider: n), False)
      Error(_) -> #(model, effect.none())
    }
    SetSpeed(value) -> case float.parse(value) {
      Ok(rate) -> #(Model(..model, speed: rate), effect.from(fn(_) {
        render.set_speed(rate)
      }))
      Error(_) -> case int.parse(value) {
        Ok(n) -> {
          let rate = int.to_float(n)
          #(Model(..model, speed: rate), effect.from(fn(_) { render.set_speed(rate) }))
        }
        Error(_) -> #(model, effect.none())
      }
    }
    ResetClock -> #(model, effect.from(fn(_) { render.reset_clock() }))
    OpenOrbit -> open_drawing(model, data.create(model.library, orbit.name, orbit.source))
    SelectDrawing("") -> {
      let name = string.trim(data.prompt_drawing_name())
      case name {
        "" -> #(Model(..model, select_generation: model.select_generation + 1), effect.none())
        _ -> open_drawing(model, data.create(model.library, name, default_code))
      }
    }
    SelectDrawing(name) -> open_drawing(model, data.select(model.library, name))
  }
}

// ── View ──────────────────────────────────────────────────────────────────
//
// Two side-by-side panes: the code editor on the left and its rendered output on
// the right. The code column can be hidden to expand the right pane.

pub fn view(model: Model) -> Element(Msg) {
  let app_class = case model.code_open {
    True -> "app"
    False -> "app code-hidden"
  }
  // The code column still exists even when hidden (CSS collapses it) so the
  // mounted CodeMirror editor keeps its state across show/hide.
  html.div([attr.class(app_class)], [
    html.div([attr.class("code-col")], [
      editor.view_panel(ToggleCode),
    ]),
    view_anim(model),
  ])
}

fn view_anim(model: Model) -> Element(Msg) {
  html.div([attr.class("animation-col")], [
    html.div([attr.class("control-panel")], [
      html.label([], [html.text("Drawing"), keyed.div([], [#(int.to_string(model.select_generation), view_library(model))])]),
      html.label([], [
        html.text("Shape: " <> int.to_string(model.shape_slider)),
        html.input([
          attr.type_("range"), attr.attribute("min", "0"),
          attr.attribute("max", "100"), attr.attribute("step", "1"),
          attr.value(int.to_string(model.shape_slider)),
          attr.attribute("data-test-id", "shape-slider"),
          event.on_input(SetShape),
          event.on_change(SetShape),
        ]),
      ]),
      html.label([], [
        html.text("Speed: " <> float.to_string(model.speed) <> "×"),
        html.input([
          attr.type_("range"), attr.attribute("min", "-3"),
          attr.attribute("max", "3"), attr.attribute("step", "0.25"),
          attr.value(float.to_string(model.speed)),
          attr.attribute("data-test-id", "speed-slider"),
          event.on_input(SetSpeed),
          event.on_change(SetSpeed),
        ]),
      ]),
      html.button([attr.class("icon-btn"), event.on_click(ResetClock)], [html.text("Reset")]),
      html.button([attr.class("icon-btn orbit-button"), event.on_click(OpenOrbit)], [html.text("Orbit Studio")]),
    ]),
    view_orbit_guide(),
    html.div([attr.class("canvas-area")], [
      view_reveal_code(model),
      html.canvas([attr.id("animation-canvas"), attr.class("canvas")]),
      case model.output {
        "" -> element.none()
        message -> html.pre([attr.class("drawing-error"), attr.attribute("role", "alert")], [html.text(message)])
      },
    ]),
  ])
}

fn view_orbit_guide() -> Element(Msg) {
  html.details([attr.class("orbit-guide")], [
    html.summary([], [html.text("Orbit Studio · circles, arcs & color guide")]),
    html.p([], [html.text("Open Orbit Studio for an editable demo. Changes save automatically; reopening keeps your edits. Shape spreads the rings, Reset replays, and negative Speed rewinds.")]),
    html.pre([], [html.text("Circle(center, radius, color)\nArc(center, radius, angle, sweep, color)\nColorLine(start, end, color)\n\nPath(Circle(Point(0, 0), 120, 2), 0, 30, 4)")]),
    html.p([], [html.text("Use integer values. Radius: 1–2000. Angles are degrees; 0 points right. Positive sweep turns clockwise; negative turns counterclockwise. Sweep: −360 to 360. Wrap every shape in Path(shape, start, end, thickness).")]),
    html.div([attr.class("orbit-palette")], list.index_map(render.palette, fn(color, index) {
      html.span([attr.style("border-color", color)], [html.text(int.to_string(index) <> " · " <> color)])
    })),
  ])
}

fn view_library(model: Model) -> Element(Msg) {
  html.select([
    attr.attribute("data-test-id", "drawing-select"),
    attr.value(model.library.selected),
    event.on_change(SelectDrawing),
  ], list.append(
    list.map(model.library.drawings, fn(pair) {
      html.option([attr.value(pair.0), attr.selected(pair.0 == model.library.selected)], pair.0)
    }),
    [html.option([attr.value("")], "+ New drawing…")],
  ))
}

// The button that brings the code column back, overlaid on the top-left of the
// right pane. Nothing is rendered while the column is already showing (its own
// header holds the button that hides it).
fn view_reveal_code(model: Model) -> Element(Msg) {
  case model.code_open {
    True -> element.none()
    False ->
      html.button(
        [
          attr.class("icon-btn reveal-code"),
          attr.attribute("title", "Show code"),
          event.on_click(ToggleCode),
        ],
        [html.text("⟩")],
      )
  }
}

// ── Main ───────────────────────────────────────────────────────────────────────

pub fn main() -> Nil {
  let app = lustre.application(init, update, view)
  let assert Ok(_) = lustre.start(app, "#app", Nil)
  Nil
}
