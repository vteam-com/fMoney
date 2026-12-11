#!/bin/sh
# Builds the promo video: captures fresh screenshots of the app on macOS, then renders
# build/promo/fMoney_promo.mp4. See tool/promo_video/README.md to change the storyboard.
#
#   tool/promo_video.sh                     capture the screenshots, then render the video
#   tool/promo_video.sh --render            render only, reusing the last screenshots (after a storyboard edit)
#   tool/promo_video.sh --preview 5,17.5    save the frames at those seconds as PNGs, to check an edit quickly
#
# Needs macOS, Flutter, python3 and ffmpeg (brew install ffmpeg). Pillow is installed in build/promo/venv.
set -e
cd "$(dirname "$0")/.."

OUT_DIR="$PWD/build/promo"
SHOTS="$OUT_DIR/shots"
VENV="$OUT_DIR/venv"
VIDEO="$OUT_DIR/fMoney_promo.mp4"
ICON="macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_1024.png"
RENDER="tool/promo_video/render_promo_video.py"

command -v ffmpeg > /dev/null || { echo "ffmpeg is missing: brew install ffmpeg"; exit 1; }
command -v python3 > /dev/null || { echo "python3 is missing"; exit 1; }

if [ ! -x "$VENV/bin/python" ]; then
	echo "--------------- Python environment (Pillow)"
	mkdir -p "$OUT_DIR"
	python3 -m venv "$VENV"
	"$VENV/bin/pip" install --quiet --disable-pip-version-check Pillow
fi

render() {
	"$VENV/bin/python" "$RENDER" --shots "$SHOTS" --icon "$ICON" "$@"
}

case "$1" in
--preview)
	[ -n "$2" ] || { echo "Usage: tool/promo_video.sh --preview 5,17.5"; exit 1; }
	mkdir -p "$OUT_DIR/preview"
	render --out "$OUT_DIR/preview/frame" --preview "$2"
	exit 0
	;;
--render) ;;
"")
	echo "--------------- Capture screenshots (the app window opens; leave it alone until it closes)"
	rm -rf "${SHOTS:?}"
	mkdir -p "$SHOTS"
	flutter test integration_test/promo_video_capture_test.dart -d macos --dart-define=PROMO_OUT="$SHOTS"
	;;
*)
	echo "Unknown option $1: see the top of tool/promo_video.sh"
	exit 1
	;;
esac

echo "--------------- Render video"
render --out "$VIDEO"
echo "Done: $VIDEO"
