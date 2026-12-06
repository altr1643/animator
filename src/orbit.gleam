//// An original editable demo, kept separate from the supplied examples.

pub const name = "Orbit Studio"

pub const source = "// ORBIT STUDIO - concentric signals and a crescent moon
// Move Shape to spread the rings. Reset to replay; negative Speed rewinds.
// Colors: 0 ice, 1 violet, 2 rose, 3 amber, 4 mint, 5 cream, 6 blue, 7 white.
fn draw(shape_slider: Int) -> List(Path) {
  let center = Point(-60, 0)
  let gap = 22 + shape_slider / 5
  [
    Path(Circle(center, 32, 3), 0, 18, 5),
    Path(Arc(center, 52, 20, 300, 5), 4, 24, 2),
    Path(Arc(Point(280, -230), 48, 45, 270, 7), 10, 30, 5),
    Path(Arc(Point(295, -230), 35, 80, 200, 1), 15, 35, 2),
    Path(ColorLine(Point(-385, 295), Point(300, 295), 6), 0, 50, 2),
    Path(Circle(Point(-385, 295), 8, 4), 0, 10, 3),
    Path(Circle(Point(300, 295), 8, 2), 40, 50, 3),
    ..rings(6, gap, center)
  ]
}

fn rings(n: Int, gap: Int, center: Point) -> List(Path) {
  case n > 0 {
    True -> [
      Path(Circle(center, 65 + n * gap, n % 8), n * 3, 35 + n * 3, 1),
      Path(Arc(center, 72 + n * gap, n * 47, -110, { n + 2 } % 8), n * 4, 45 + n * 4, 4),
      ..rings(n - 1, gap, center)
    ]
    False -> []
  }
}
"
