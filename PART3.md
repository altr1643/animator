# Part 3: Orbit Studio

This branch adds animated circles, directional arcs, and eight selectable colors to the team's completed Animator. It also includes a manual GitHub Pages workflow. No push or deployment has been performed. Problem 14 is intentionally omitted following the team's plan; `video_url` remains empty.

## Try it

Use Node.js 22 or later and Gleam 1.14.0 or later. From this project folder:

```powershell
gleam dev
```

Open http://localhost:8000 and click **Orbit Studio**. Move **Shape** to spread the rings, **Reset** to replay, and **Speed** below zero to rewind. Expand the guide for syntax and the color key. The demo becomes a normal saved drawing: reopening it preserves edits. The original example drawings remain in the menu.

The local Codex workspace includes a portable compiler. Without installing Gleam globally, run this from the prepared checkout:

```powershell
$env:PATH = (Resolve-Path '..\..\work\tools\gleam').Path + ';' + $env:PATH
gleam dev
```

On Windows, Gleam can require Developer Mode to create dependency symlinks. This prepared checkout already contains a local copy of Lustre's static assets for builds without that permission. A new checkout may need Developer Mode or a directory copy from `build/packages/lustre/priv` to `build/dev/javascript/lustre/priv` after downloading dependencies.

## New shape syntax

```gleam
fn draw(shape_slider: Int) -> List(Path) {
  [
    Path(Circle(Point(0, 0), 100 + shape_slider, 2), 0, 30, 4),
    Path(Arc(Point(0, 0), 180, 45, -270, 4), 10, 50, 3),
    Path(ColorLine(Point(-250, 230), Point(250, 230), 6), 0, 50, 2),
  ]
}
```

- `Circle(center, radius, color)` draws a closed circle.
- `Arc(center, radius, angle, sweep, color)` draws a signed arc. Angles are degrees; zero points right. Positive sweep moves clockwise because canvas y increases downward. Negative sweep moves counterclockwise.
- `ColorLine(start, end, color)` adds a chosen color to a line.
- Radius must be an integer from 1 to 2000. Sweep must be from -360 to 360. Zero sweep produces a stationary point. Angles wrap around 360 degrees.
- Colors: 0 ice, 1 violet, 2 rose, 3 amber, 4 mint, 5 cream, 6 blue, 7 white.

The new shapes use the existing `Path(shape, start, end, thickness)` timing. Start and end use tenths of a second. Curves have at most 121 sampled points; this keeps geometry bounded and works with the existing canvas animation loop. Original `Point`, `Line`, and `Path` signatures are unchanged. The only Phase 1 edit is adding three entries to the constructor table; its interpreter logic is unchanged. The supplied `test/` directory and Sami's storage implementation are unchanged.

## Validation

```powershell
gleam test -- q1 q2 q3 q4 q5 q6 q7 q8 q9 q10 q11 q12
node scripts/check-extension.mjs
gleam dev publish
```

All 88 provided checks for q1-q12 passed locally. The q9-q11 checks only verify required element identifiers; they are not Gradescope's hidden browser tests. The q12 check only verifies description length. Additional checks verify circle closure/radius, signed arc endpoints, timing, all colors, invalid values, original line rendering, and the demo at all 101 slider settings. Browser checks verify rendering, playback controls, the guide, saved edits/reload, reopening without duplicate drawings, an invalid-radius error, and opening the original fan drawing. The static build succeeds. The GitHub Actions workflow and public URL cannot be verified until you deploy.

`extension.txt` was written before implementation and exceeds both 80 words and 400 characters.

## Push your branch yourself

The prepared checkout has Git history and is already on `part-3-orbit-studio`. It is separate from the original Downloads ZIP folder. Open PowerShell:

```powershell
cd 'C:\Users\kobew\Documents\Codex\2026-12-05\i-need-to-do-part-3\outputs\animator-part3'
git status
git diff
git add .gitignore .github/workflows/pages.yml PART3.md extension.txt animator.css src/app.gleam src/drawing.gleam src/evaluator.gleam src/render.gleam src/shape.gleam src/orbit.gleam src/orbit_math.mjs scripts/check-extension.mjs
git diff --cached --stat
git commit -m "Add Orbit Studio circles, arcs, colors and Pages workflow"
git fetch origin
git merge origin/main
git push -u origin part-3-orbit-studio
```

If a merge reports conflicts, resolve them before pushing; do not force-push. If Git asks for your identity, set your own name and email using repository-local `git config user.name` and `git config user.email`, then retry the commit. Authenticate as the collaborator account with repository access.

Open https://github.com/altr1643/animator/compare/main...part-3-orbit-studio and create a pull request. Suggested title: **Add Orbit Studio shapes and GitHub Pages setup**. Ask your team to review and merge it into `main`.

## Problem 13: publish after merging

1. In the team repository, open **Settings → Pages**. Under **Build and deployment**, choose **GitHub Actions** as the source. Alan may need to do this if you lack repository administration permissions.
2. Open **Actions → Deploy Animator to GitHub Pages → Run workflow**. Choose `main` and run it. The workflow is deliberately manual and only permits deployment from `main`.
3. Wait for the workflow to finish and open the URL reported by the deployment. The expected address is https://altr1643.github.io/animator/ and that is the configured `public_url` in `src/app.gleam`.
4. Test the live app: open Orbit Studio, change Shape and Speed, edit a drawing, reload, and confirm it is retained. Localhost and GitHub Pages have separate drawing libraries.
5. Once live, run `gleam test -- q13`. If GitHub reports a different site address, update `public_url` to that actual address, commit/push the correction, merge it, and rerun the manual workflow.

The workflow compiles, runs q1-q12 and the extension checks, creates `public/`, uploads that folder, and deploys it. Generated `public/` and `build/` files are ignored by Git. Do not upload the uncompiled source folder directly as a Pages website.

GitHub workflow reference: https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages

## Team handoff and submission

The separate output screenshots show the extension, its guide, and input validation; Sami can add these to the team's screenshot document. They show the locally running app, not a completed public deployment. Add a live-site screenshot after publishing. The source ZIP includes the unchanged original tests and the additional extension check script, but no Git history, generated build files, or private credentials. Use the prepared checkout above for pushing; the ZIP is for source handoff/submission.

Suggested team update after you have pushed: “Phase 3's circles, arcs, and color extension is ready on the part-3-orbit-studio branch. Existing local checks pass, and the Orbit Studio demo is editable and saved. The PR also adds a manual GitHub Pages workflow. After merging, we need to choose GitHub Actions in Pages settings and run the deployment. Problem 14 is omitted per our plan.”

Skipping Problem 14 follows the team discussion, but the pasted assignment still lists it for one point. Confirm any exemption with your instructor; this implementation does not satisfy q14. The screenshots document also remains part of the team's submission work.
