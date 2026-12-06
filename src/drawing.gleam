//// Drawing a program: call its draw function on the shape slider's value and
//// convert the list it returns into the Paths the animator renders.
////
//// The user's integers become the Float fields the geometry needs.

import errors.{type EvalError, BadDrawing, PathLimit}
import evaluator.{type GlobalFrame, type Value, VData, VInt, VList}
import gleam/int
import gleam/list
import gleam/result
import limits
import shape.{type Path, type Point, type Shape, Line, Path, Point}

/// Call the program's draw function on shape_slider, returning its list of
/// paths or the evaluation error, so the app can show failures.
pub fn try_draw(
  shape_slider: Int,
  global: GlobalFrame,
) -> Result(List(Path), EvalError) {
  case evaluator.run("draw", [VInt(shape_slider)], global) {
    Ok(VList(items)) ->
      // The step allowance bounds what evaluation can build, but the
      // renderer redraws every path each frame, so a finished drawing is
      // also capped.
      case list.length(items) > limits.path_limit {
        True -> Error(PathLimit)
        False -> list.try_map(items, to_path)
      }
    Ok(_) -> Error(BadDrawing("return value of draw is not a list"))
    Error(err) -> Error(err)
  }
}

fn to_path(v: Value) -> Result(Path, EvalError) {
  case v {
    VData("Path", [shape, VInt(start), VInt(end), VInt(thickness)]) -> {
      use s <- result.try(to_shape(shape))
      Ok(Path(
        s,
        int.to_float(start),
        int.to_float(end),
        int.to_float(thickness),
      ))
    }
    _ -> Error(BadDrawing("some element is not a well-formed path"))
  }
}

fn to_shape(v: Value) -> Result(Shape, EvalError) {
  case v {
    VData("Circle", [center, VInt(radius), VInt(color)]) -> {
      use c <- result.try(to_point(center))
      use _ <- result.try(check_curve(radius, 360, color))
      Ok(shape.Circle(c, int.to_float(radius), color))
    }
    VData("Arc", [center, VInt(radius), VInt(angle), VInt(sweep), VInt(color)]) -> {
      use c <- result.try(to_point(center))
      use _ <- result.try(check_curve(radius, sweep, color))
      Ok(shape.Arc(
        c,
        int.to_float(radius),
        int.to_float(angle % 360),
        int.to_float(sweep),
        color,
      ))
    }
    VData("ColorLine", [start, end, VInt(color)]) -> {
      use a <- result.try(to_point(start))
      use b <- result.try(to_point(end))
      use _ <- result.try(check_color(color))
      Ok(shape.ColorLine(a, b, color))
    }
    VData("Circle", _) ->
      Error(BadDrawing("Circle expects (Point, integer radius, integer color)"))
    VData("Arc", _) ->
      Error(BadDrawing(
        "Arc expects (Point, integer radius, integer angle, integer sweep, integer color)",
      ))
    VData("ColorLine", _) ->
      Error(BadDrawing("ColorLine expects (Point, Point, integer color)"))
    VData("Line", [start, end]) -> {
      use a <- result.try(to_point(start))
      use b <- result.try(to_point(end))
      Ok(Line(a, b))
    }
    _ -> Error(BadDrawing("a Path's shape must be a recognized shape"))
  }
}

fn check_color(color: Int) -> Result(Nil, EvalError) {
  case color >= 0 && color <= 7 {
    True -> Ok(Nil)
    False -> Error(BadDrawing("color must be a palette index from 0 to 7"))
  }
}

fn check_curve(radius: Int, sweep: Int, color: Int) -> Result(Nil, EvalError) {
  case radius >= 1 && radius <= 2000, sweep >= -360 && sweep <= 360 {
    False, _ -> Error(BadDrawing("radius must be an integer from 1 to 2000"))
    _, False ->
      Error(BadDrawing("arc sweep must be between -360 and 360 degrees"))
    True, True -> check_color(color)
  }
}

fn to_point(v: Value) -> Result(Point, EvalError) {
  case v {
    VData("Point", [VInt(x), VInt(y)]) ->
      Ok(Point(int.to_float(x), int.to_float(y)))
    _ -> Error(BadDrawing("expected a Point"))
  }
}
