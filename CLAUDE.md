# Ellis Kim — personal site

Live at https://ellis-kim.vercel.app (Vercel deploys every push to `main`). Static site: no build step, no framework.

## Files
- `index.html` — markup and all CSS. Loads `content.js`, then `world.js` (classic scripts sharing one global scope, so don't redeclare a top-level name in both).
- `content.js` — all of Ellis's content and UI: shops (bookstore, café, music hall, cinema, dojo), museum data (`MADE`, `WORKED`, `LED`, `HONOURS`), goals (`GOALS`, `ART`), modals, cover-art lookups (Open Library, iTunes, fetched in the visitor's browser), and the hall item lists (`MUSEUM`, `GARDEN`). Most content edits happen here.
- `world.js` — WebGL2 engine: scene switching with mist transitions, cameras, scroll flight between the seasons, drag/swipe look, labels projected onto 3D positions, picking, rooms. Fetches the shaders from `shaders/`.
- `shaders/clouds.glsl` — hero: volumetric clouds, the paper plane, and 3D Ellis sketching on a cloud.
- `shaders/isles.glsl` — the four seasons on one landscape (it kept its old file name): I spring, a cottage under a cherry tree (who I am); II summer in Toronto with the CN Tower (work); III autumn woods with a glass pavilion (goals); IV a winter night, a cottage by a frozen lake under the aurora (what's next). `uSeason` (0–3) turns grass, trees, lakes and weather (petals, leaves, snow) as she flies. `ground()` is mirrored in `world.js` (`groundAt`) so flights stay above the land and treetops: change both together. Also the plane's wake, shore foam, and the CN Tower beacon.
- `shaders/town.glsl` — inside spring: Blossom Lane, five pastel shopfronts on a cobbled lane with lamp posts, flower boxes and cherry trees, a park behind. No falling petals here: the lane stays still.
- `shaders/hall.glsl` — `uKind 0`: Toronto museum rotunda (objects on plinths, photos on easels); `uKind 1`: glass garden pavilion with goal paintings that colour in on hover. 24 slots in a ring; per-slot data in `uItem[24]` (shape, hover, atlas cell, group). Photos and paintings are packed into one texture atlas in `world.js`.
- Photos sit at the repo root (`deca-medal.jpg`, `icdc.jpg`, ...), referenced by bare filename.

## Running locally
Shaders load with `fetch`, so use a server: `python3 -m http.server` in the repo, then open http://localhost:8000.

## Rendering
Scenes are ray-marched into an offscreen buffer at `scale` × the screen's device pixels (capped at 2× DPR), then upscaled to the full canvas with a contrast-adaptive sharpen (`upscale()`). `scale` adapts to frame rate (0.25–1).

## Flight choreography (`world.js`)
- Hero runs `heroMode`: `in` (she rides the plane in) → `rest` (the plane settles onto her cloud and she sketches on it) → `out` (she takes off, and the mist only starts once she's away). The rider is drawn at the plane's scale × `RK`; `DOCK` is where the plane sits so the rider exactly matches the seated Ellis, so the hop is seamless.
- Season hops are scroll-driven: `SEG` holds each hop's waypoints, `CHASE` the camera distance/height/look-down, `FOCUS` an optional point to orbit (the winter cottage), `TRANSIT` the caption shown mid-flight. `above()` lifts the plane and camera over land and trees, and lets them skim low over lakes.

## Debug hooks
`window.__sim` in `world.js`: `scene(k)`, `render()`, `look(yaw,pitch)`, `scale(v)`, `state()`, `hover(k)`, `land()`, `hero(mode, secondsAgo)`, `isle(v)` (0–3 along the season flights). Handy with Playwright: stop requestAnimationFrame and render specific frames.

## Design rules Ellis has asked for
- Minimal, detailed, high-standard; not bold. Type: Instrument Serif (400) for display, Geist 300–500 for body. One sage accent `#3e6b52`.
- Text floats on the 3D scenes: no boxes behind text. Legibility comes from a soft white text glow, plus a feathered radial wash of light behind the world panels (`.istick::before`, no edges).
- Keep motion calm: weather (petals, leaves, snow) is sparse and small, far layers only. Ellis asked for less of it because it looked messy.
- Each world panel is a short brief (2 sentences) and its button(s); no lists. Buttons are sage, not black.
- Copy is specific and plain: real names, numbers and habits, not slogans. Kickers are a single italic serif word ("Spring"), no dashes, no uppercase tracking, no "World I ·" numbering. Scene labels are glowing text with no chip.
- The scroll cue is "Scroll to fly to" over the next stop's name in Instrument Serif, with a thin animated line; no pill.
- Character: shoulder-length straight smooth black hair with a middle part, no glasses, red sweater, white scarf with pink stripes, grey mid-calf dress, holding a pencil over a sketchbook.
- Ellis always arrives riding the paper plane and settles it onto her cloud. Moving on, she flies ahead and the camera follows her. No paper plane on her name.
- Home page is only a welcome line ("So glad you found your way here") and her name, plus the "Scroll to fly to …" cue. No description, no button, no kicker dash. Speech bubble cycles "I'm a reader / product designer / founder / …".
- 360° look by drag and two-finger sideways swipe. No arrow buttons, no progress counters, no time-of-day control.
- Don't draw copyrighted characters (e.g. Toothless) or recreate cover art; real covers come only from the lookups above.
- Contact: the "Email me" button is a mailto link set by `EMAIL` near the top of `content.js`.

## Still open
- Links for Minutely, Take Two and @lockinwithellis; dates for the DECA presidency and the Taiwan teaching camp; oboe photos/videos.
