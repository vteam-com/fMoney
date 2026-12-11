# Promo video

A 45-second, 1920x1080 promo of fMoney made from real screenshots of the app. Run on macOS:

```sh
tool/promo_video.sh                    # capture fresh screenshots, then render
tool/promo_video.sh --render           # render only, reusing the last screenshots
tool/promo_video.sh --preview 5,17.5   # save the frames at 5 s and 17.5 s as PNGs
```

The video is written to `build/promo/fMoney_promo.mp4`, the screenshots to `build/promo/shots/`, and the previews
to `build/promo/preview/`. Needs Flutter, `python3` and `ffmpeg` (`brew install ffmpeg`). The script installs Pillow
in `build/promo/venv` on first run.

## How it works

1. `integration_test/promo_video_capture_test.dart` starts the app in a 1600x900 window with the Teal theme, loads
   the demo data, adds a EUR bank account (in memory only), walks through the views and saves one PNG per view
   (3200x1800). It is skipped unless `PROMO_OUT` is set, so `tool/test.sh` does not run it.
2. `render_promo_video.py` draws every frame (captions, framed screenshot, highlight rings, labels, progress bar) and
   pipes them to ffmpeg.

## Changing the video

Everything you normally change is in the `STORYBOARD` section of `render_promo_video.py`: one entry per scene, in
order. The video length is the sum of the scene durations.

- `Card(seconds, lines)`: the app icon over centered lines `(text, font, color, y)`. The text `fMoney` is drawn
  with a teal "f".
- `Shot(seconds, eyebrow, title, description, parts, rings)`: a captioned screenshot.
  - `parts`: `(screenshot name, seconds, label)`. Several parts cut from one screenshot to the next; a label shows in
    a teal tag at the top-right.
  - `rings`: `(rect, start, end, label)` highlights a part of the screenshot from `start` to `end` seconds into the
    scene (`None` = until the scene ends). `rect` is `(x, y, width, height)` in the 1600x900 logical window, so
    measure it on a screenshot scaled to half size.
- `Chips(seconds, eyebrow, title, chips, footer)`: a row of chips that pop in one by one.

After an edit, check it with `--preview`, then run `--render`. Recapture (no option) after the app changes.

### Adding a screenshot

Add a step to `promo_video_capture_test.dart` that navigates to the view and calls `_shot(tester, 'my_view')`, then
use `'my_view'` in a `Shot` part. A step that cannot find its control fails the capture with the name of that control.

### When the app's layout changes

Ring rectangles point at fixed positions in the screenshots. If a view moves, preview the scene and adjust its
`rect` values.
