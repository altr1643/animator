// Run after `gleam build`: node scripts/check-extension.mjs
// Additional checks live outside the supplied test/ directory.
import assert from "node:assert/strict";
import { global_frame } from "../build/dev/javascript/animator/builtins.mjs";
import { parse_program } from "../build/dev/javascript/animator/parser.mjs";
import { try_draw } from "../build/dev/javascript/animator/drawing.mjs";
import { render_path } from "../build/dev/javascript/animator/render.mjs";
import { source } from "../build/dev/javascript/animator/orbit.mjs";

function run(code, slider = 10) {
  const parsed = parse_program(code, global_frame());
  assert(parsed.isOk(), `program should parse: ${parsed[0]}`);
  return try_draw(slider, parsed[0]);
}
function shape(expression) {
  return run(`fn draw(s: Int) -> List(Path) { [Path(${expression}, 3, 23, 4)] }`);
}
function rendered(expression) {
  const result = shape(expression);
  assert(result.isOk(), expression);
  const path = render_path([...result[0]][0], "#123456");
  assert.equal(path.start, 3);
  assert.equal(path.end, 23);
  assert.equal(path.thickness, 4);
  return { ...path, points: [...path.points] };
}
const circle = rendered("Circle(Point(10, 20), 100, 2)");
assert.equal(circle.points.length, 121);
assert.equal(circle.color, "#ff88b5");
assert.deepEqual(circle.points[0], circle.points.at(-1));
for (const p of circle.points) {
  assert(Math.abs(Math.hypot(p.x - 10, p.y - 20) - 100) < 1e-8);
}
for (const sweep of [-360, -90, 0, 1, 90, 360]) {
  const arc = rendered(`Arc(Point(0, 0), 80, 0, ${sweep}, 4)`);
  assert(arc.points.length >= 2 && arc.points.length <= 121);
  const endpoint = arc.points.at(-1);
  assert(Math.abs(endpoint.x - 80 * Math.cos(sweep * Math.PI / 180)) < 1e-8);
  assert(Math.abs(endpoint.y - 80 * Math.sin(sweep * Math.PI / 180)) < 1e-8);
}
for (const expression of [
  "Circle(Point(0, 0), 0, 0)", "Circle(Point(0, 0), -1, 0)",
  "Circle(Point(0, 0), 2001, 0)", "Circle(Point(0, 0), 10, -1)",
  "Circle(Point(0, 0), 10, 8)", "Circle(True, 10, 0)",
  "Circle(Point(0, 0), True, 0)", "Arc(Point(0, 0), 10, 0, 361, 0)",
  "Arc(Point(0, 0), 10, 0, -361, 0)", "ColorLine(Point(0, 0), Point(1, 1), 8)",
]) assert(!shape(expression).isOk(), `should reject ${expression}`);
for (let color = 0; color < 8; color++) {
  assert(shape(`ColorLine(Point(0, 0), Point(1, 1), ${color})`).isOk());
}
const line = rendered("Line(Point(0, 0), Point(100, 100))");
assert.equal(line.points.length, 2);
assert.equal(line.color, "#123456");
for (let slider = 0; slider <= 100; slider++) {
  const result = run(source, slider);
  assert(result.isOk(), `demo slider ${slider}`);
  assert.equal([...result[0]].length, 19);
}
console.log("PASS: geometry, closure, arc direction/endpoints, timing, all 8 colors, invalid inputs, legacy lines, and demo at all 101 slider values.");
