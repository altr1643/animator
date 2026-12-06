//// Convert each shape into a list of points called a RenderPath.

import gleam/float
import gleam/int
import gleam/list
import shape.{type Path, type Point, Arc, Circle, ColorLine, Line, Point}

@external(javascript, "./orbit_math.mjs", "sin")
fn sin(angle: Float) -> Float

@external(javascript, "./orbit_math.mjs", "cos")
fn cos(angle: Float) -> Float

/// Indices are shared by the interpreted constructors and the UI color key.
pub const palette = [
  "#89ddff",
  "#c3a6ff",
  "#ff88b5",
  "#ffc56e",
  "#8de0b1",
  "#fff0b3",
  "#7ba7ff",
  "#f3f5ff",
]

fn palette_color(index: Int) -> String {
  case list.first(list.drop(palette, index)) {
    Ok(color) -> color
    Error(_) -> "#89ddff"
  }
}

// At most 121 samples per curve. Equal angular steps yield equal-length
// chords, matching the canvas's existing progress-by-point animation.
fn curve(
  center: Point,
  radius: Float,
  angle: Float,
  sweep: Float,
) -> List(Point) {
  let steps =
    int.max(
      1,
      float.truncate(float.ceiling(float.absolute_value(sweep) /. 3.0)),
    )
  list.index_map(list.repeat(Nil, steps + 1), fn(_, i) {
    let degrees = angle +. sweep *. int.to_float(i) /. int.to_float(steps)
    // Use the first angle for the final full-circle point to close it exactly.
    let degrees = case i == steps && float.absolute_value(sweep) == 360.0 {
      True -> angle
      False -> degrees
    }
    let radians = degrees *. 3.141592653589793 /. 180.0
    Point(
      center.x +. radius *. cos(radians),
      center.y +. radius *. sin(radians),
    )
  })
}

/// One path as canvas.mjs setDrawing consumes it (field by field): the
/// polyline, stroke colour/width, and the start and end times (in tenths of a second)
/// between which the reveal runs — so the renderer's clock needs no shape
/// knowledge.
pub type RenderPath {
  RenderPath(
    points: List(Point),
    thickness: Float,
    color: String,
    start: Float,
    end: Float,
  )
}

// ── The canvas (canvas.mjs) ───────────────────────────────────────────────────

/// Replace the drawing being animated in the page's
/// `<canvas id="animation-canvas">` element. If that element doesn't appear within
/// about 10 seconds, this logs an error to the browser console. This keeps the
/// current time, so a drawing that replaces a finished one appears complete. To
/// animate it from the start, also call reset_clock.
@external(javascript, "./canvas.mjs", "setDrawing")
pub fn set_drawing(paths: List(RenderPath)) -> Nil

/// Set the animation's speed, as a multiple of its normal speed: 1.0 is normal and
/// is where it starts, 0.0 pauses, and a negative rate plays it backward.
/// Time stops at the start of the drawing and when its last path finishes, so
/// playing a finished drawing again takes a call to reset_clock.
@external(javascript, "./canvas.mjs", "setSpeed")
pub fn set_speed(rate: Float) -> Nil

/// Jump the animation back to its start, where the canvas is empty.
@external(javascript, "./canvas.mjs", "resetClock")
pub fn reset_clock() -> Nil

pub fn render_path(path: Path, color: String) -> RenderPath {
  case path.shape {
    Line(a, b) ->
      RenderPath([a, b], path.thickness, color, path.start, path.end)
    ColorLine(a, b, index) ->
      RenderPath(
        [a, b],
        path.thickness,
        palette_color(index),
        path.start,
        path.end,
      )
    Circle(center, radius, index) ->
      RenderPath(
        curve(center, radius, 0.0, 360.0),
        path.thickness,
        palette_color(index),
        path.start,
        path.end,
      )
    Arc(center, radius, angle, sweep, index) ->
      RenderPath(
        curve(center, radius, angle, sweep),
        path.thickness,
        palette_color(index),
        path.start,
        path.end,
      )
  }
}
