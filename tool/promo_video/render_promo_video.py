"""Renders the fMoney promo video from the app screenshots taken by integration_test/promo_video_capture_test.dart.

Run it through tool/promo_video.sh. To change the video, edit the STORYBOARD section below (see README.md).

Screenshots are 3200x1800 PNGs of a 1600x900 logical window. Every rectangle in the storyboard
(highlight rings) is in those logical coordinates: (x, y, width, height), origin at the window's top-left.
"""
import argparse
import os
import subprocess

from PIL import Image, ImageDraw, ImageFilter, ImageFont

parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
parser.add_argument('--shots', required=True, help='folder of the captured PNG screenshots')
parser.add_argument('--icon', required=True, help='app icon PNG (square)')
parser.add_argument('--out', required=True, help='output .mp4, or output prefix with --preview')
parser.add_argument('--preview', help='comma-separated seconds: save those frames as PNGs instead of the video')
args = parser.parse_args()

# ---------------------------------------------------------------------------------------------------------------------
# Look
# ---------------------------------------------------------------------------------------------------------------------
W, H, FPS = 1920, 1080, 30
FRAME_X, FRAME_Y, FRAME_W, FRAME_H = 200, 200, 1520, 855  # where the 16:9 screenshot sits
SHOT_SCALE = 2  # screenshot pixels per logical pixel
LOGICAL_W = 1600  # logical width of the captured window
BG_TOP, BG_BOTTOM = (244, 250, 251), (224, 241, 244)  # teal-tinted background gradient
GLOW = (160, 220, 230)
ACCENT = (0, 122, 140)  # teal, readable on the light background
INK = (20, 32, 36)
MUTED = (70, 88, 94)
SHADOW_COLOR = (10, 40, 50)


def font(weight, size):
    """Returns SF Pro Display at weight (Regular, Medium, Semibold, Bold), or the system SF font."""
    path = f'/Library/Fonts/SF-Pro-Display-{weight}.otf'
    if os.path.exists(path):
        return ImageFont.truetype(path, size)
    system = ImageFont.truetype('/System/Library/Fonts/SFNS.ttf', size)
    system.set_variation_by_name(weight)
    return system


F_EYEBROW = font('Semibold', 24)
F_TITLE = font('Bold', 58)
F_DESC = font('Regular', 31)
F_PILL = font('Semibold', 40)
F_BIG = font('Bold', 132)
F_TAG = font('Medium', 44)
F_HOOK = font('Semibold', 40)
F_SMALL = font('Regular', 30)


# ---------------------------------------------------------------------------------------------------------------------
# Scene types
# ---------------------------------------------------------------------------------------------------------------------
def ease(t):
    """Smoothstep of t clamped to 0..1."""
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def ease_out(t):
    """Cubic ease-out of t clamped to 0..1."""
    t = max(0.0, min(1.0, t))
    return 1 - (1 - t) ** 3


def make_background():
    """Builds the gradient background with two soft glows."""
    bg = Image.new('RGB', (W, H))
    d = ImageDraw.Draw(bg)
    for y in range(H):
        d.line([(0, y), (W, y)], fill=tuple(int(BG_TOP[i] + (BG_BOTTOM[i] - BG_TOP[i]) * y / H) for i in range(3)))
    glow = Image.new('L', (W, H), 0)
    gd = ImageDraw.Draw(glow)
    gd.ellipse((-300, 600, 700, 1500), fill=70)
    gd.ellipse((1400, -400, 2300, 400), fill=55)
    return Image.composite(Image.new('RGB', (W, H), GLOW), bg, glow.filter(ImageFilter.GaussianBlur(160)))


BG = make_background()

FRAME_MASK = Image.new('L', (FRAME_W, FRAME_H), 0)
ImageDraw.Draw(FRAME_MASK).rounded_rectangle((0, 0, FRAME_W - 1, FRAME_H - 1), 18, fill=255)
FRAME_SHADOW = Image.new('L', (FRAME_W + 160, FRAME_H + 160), 0)
ImageDraw.Draw(FRAME_SHADOW).rounded_rectangle((80, 95, 80 + FRAME_W, 95 + FRAME_H), 18, fill=90)
FRAME_SHADOW = FRAME_SHADOW.filter(ImageFilter.GaussianBlur(28))


def load_icon():
    """Loads the app icon with rounded corners (Apple app-icon proportion, radius ~22.4% of the side)."""
    icon = Image.open(args.icon).convert('RGBA')
    mask = Image.new('L', icon.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, icon.width - 1, icon.height - 1), int(icon.width * 0.224), fill=255)
    icon.putalpha(Image.composite(icon.getchannel('A'), mask, mask))
    return icon


ICON = load_icon()

_frames = {}


def framed_shot(name):
    """Returns screenshot `name` scaled to the frame, loaded once."""
    if name not in _frames:
        path = os.path.join(args.shots, f'{name}.png')
        if not os.path.exists(path):
            raise SystemExit(f'Missing screenshot {path}: capture it in integration_test/promo_video_capture_test.dart')
        img = Image.open(path).convert('RGB')
        if name == 'language_menu':
            # The capture runs a debug build, whose Settings shows a color palette card (kDebugMode only).
            # Paint it out, as release builds show it.
            s = SHOT_SCALE
            d = ImageDraw.Draw(img)
            fill = img.getpixel((300 * s, 700 * s))
            d.rectangle((440 * s, 450 * s, 960 * s, img.height), fill=fill)
            d.rectangle((960 * s, 592 * s, 1160 * s, img.height), fill=fill)
        _frames[name] = img.resize((FRAME_W, FRAME_H), Image.LANCZOS)
    return _frames[name]


def paste(base, img, xy, alpha, mask=None):
    """Pastes img at xy with opacity alpha (0..1), using mask or img's own alpha."""
    if alpha <= 0:
        return
    m = mask if mask is not None else (img.getchannel('A') if img.mode == 'RGBA' else Image.new('L', img.size, 255))
    if alpha < 1:
        m = m.point(lambda v: int(v * alpha))
    base.paste(img.convert('RGB'), xy, m)


def text_layer(text, fnt, color, brand=False):
    """Renders one centered line of text on a transparent full-width layer; brand draws 'fMoney' with a teal 'f'."""
    layer = Image.new('RGBA', (W, fnt.size + 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    if brand:
        wf = d.textlength('f', font=fnt)
        x = (W - wf - d.textlength('Money', font=fnt)) / 2
        d.text((x, 0), 'f', font=fnt, fill=ACCENT)
        d.text((x + wf, 0), 'Money', font=fnt, fill=INK)
    else:
        d.text(((W - d.textlength(text, font=fnt)) / 2, 0), text, font=fnt, fill=color)
    return layer


def draw_ring(frame, rect, alpha, offset_y):
    """Draws a teal highlight ring around rect (logical x, y, w, h) of the framed screenshot."""
    if alpha <= 0:
        return
    s = FRAME_W / LOGICAL_W
    x0, y0 = FRAME_X + rect[0] * s, FRAME_Y + offset_y + rect[1] * s
    x1, y1 = x0 + rect[2] * s, y0 + rect[3] * s
    a = ease_out(alpha)
    grow = (1 - a) * 30 + 8
    overlay = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(overlay).rounded_rectangle((x0 - grow, y0 - grow, x1 + grow, y1 + grow), 14,
                                              fill=ACCENT + (int(28 * a),), outline=ACCENT + (int(235 * a),), width=5)
    frame.paste(overlay, (0, 0), overlay)


def draw_pill(frame, text, alpha, offset_y):
    """Draws a teal label at the top-right corner of the framed screenshot."""
    if alpha <= 0:
        return
    pw, ph = int(ImageDraw.Draw(frame).textlength(text, font=F_PILL) + 64), 76
    layer = Image.new('RGBA', (pw + 40, ph + 40), (0, 0, 0, 0))
    ImageDraw.Draw(layer).rounded_rectangle((20, 24, 20 + pw, 24 + ph), ph // 2, fill=(0, 0, 0, 60))
    layer = layer.filter(ImageFilter.GaussianBlur(8))
    d = ImageDraw.Draw(layer)
    d.rounded_rectangle((20, 20, 20 + pw, 20 + ph), ph // 2, fill=ACCENT + (255,))
    d.text((52, 32), text, font=F_PILL, fill=(255, 255, 255))
    paste(frame, layer, (FRAME_X + FRAME_W - 30 - pw - 20, FRAME_Y + 10 + offset_y), alpha)


def fade_out_at_end(t, duration):
    """1 during the scene, easing to 0 over its last 0.35 s."""
    return 1 - ease((t - (duration - 0.35)) / 0.35)


class Shot:
    """A captioned screenshot scene.

    parts: [(screenshot name, seconds, label or None)], shown one after another with a quick crossfade.
    rings: [(logical rect, start s, end s or None for the end of the scene, label or None)].
    """

    def __init__(self, duration, eyebrow, title, description, parts, rings=()):
        self.duration = duration
        self.captions = [text_layer(eyebrow.upper(), F_EYEBROW, ACCENT), text_layer(title, F_TITLE, INK),
                         text_layer(description, F_DESC, MUTED)]
        self.parts = parts
        self.rings = rings

    def render(self, t):
        f = BG.copy()
        out = fade_out_at_end(t, self.duration)
        for i, (layer, y) in enumerate(zip(self.captions, (28, 60, 136))):
            a = ease_out((t - 0.05 - i * 0.12) / 0.45) * out
            paste(f, layer, (0, int(y + (1 - a) * 18)), a)

        start = 0.0
        index = 0
        for index, (_, seconds, _) in enumerate(self.parts):
            if t < start + seconds or index == len(self.parts) - 1:
                break
            start += seconds
        name, _, label = self.parts[index]
        view = framed_shot(name)
        if index > 0 and t - start < 0.18:
            view = Image.blend(framed_shot(self.parts[index - 1][0]), view, (t - start) / 0.18)

        enter = ease_out((t - 0.1) / 0.6)
        dy = int((1 - enter) * 60)
        paste(f, Image.new('RGB', FRAME_SHADOW.size, SHADOW_COLOR), (FRAME_X - 80, FRAME_Y - 80 + dy), enter * out,
              FRAME_SHADOW)
        paste(f, view, (FRAME_X, FRAME_Y + dy), enter * out, FRAME_MASK)

        for rect, ring_start, ring_end, ring_label in self.rings:
            end = self.duration + 1 if ring_end is None else ring_end
            a = min(ease_out((t - ring_start) / 0.4), 1 - ease((t - (end - 0.25)) / 0.25)) * out
            draw_ring(f, rect, a, dy)
            if ring_label:
                draw_pill(f, ring_label, a, dy)
        if label:
            draw_pill(f, label, ease_out((t - start) / 0.25) * out, dy)
        return f


class Card:
    """The app icon over centered lines: [(text, font, color, y)]; the text 'fMoney' is drawn as the brand."""

    def __init__(self, duration, lines, fade_out=True):
        self.duration = duration
        self.lines = [(text_layer(text, fnt, color, brand=text == 'fMoney'), y) for text, fnt, color, y in lines]
        self.fade_out = fade_out

    def render(self, t):
        f = BG.copy()
        out = fade_out_at_end(t, self.duration) if self.fade_out else 1
        s = ease_out(t / 0.7)
        size = int(150 + 70 * s)
        paste(f, ICON.resize((size, size), Image.LANCZOS), ((W - size) // 2, int(310 - size / 2)), s * out)
        for i, (layer, y) in enumerate(self.lines):
            a = ease_out((t - 0.25 - i * 0.15) / 0.5) * out
            paste(f, layer, (0, int(y + (1 - a) * 20)), a)
        return f


class Chips:
    """A title with a row of chips that pop in one by one, and a footer line."""

    def __init__(self, duration, eyebrow, title, chips, footer):
        self.duration = duration
        self.eyebrow = text_layer(eyebrow.upper(), F_EYEBROW, ACCENT)
        self.title = text_layer(title, F_TITLE, INK)
        self.footer = text_layer(footer, F_DESC, MUTED)
        measure = ImageDraw.Draw(Image.new('RGB', (1, 1)))
        widths = [int(measure.textlength(c, font=F_PILL)) + 72 for c in chips]
        gap = 22
        x = (W - sum(widths) - gap * (len(chips) - 1)) // 2
        self.chips = []
        for chip, w in zip(chips, widths):
            layer = Image.new('RGBA', (w + 40, 132), (0, 0, 0, 0))
            ImageDraw.Draw(layer).rounded_rectangle((20, 26, 20 + w, 114), 44, fill=SHADOW_COLOR + (40,))
            layer = layer.filter(ImageFilter.GaussianBlur(10))
            d = ImageDraw.Draw(layer)
            d.rounded_rectangle((20, 20, 20 + w, 108), 44, fill=(255, 255, 255, 255), outline=ACCENT + (255,), width=3)
            d.text((56, 38), chip, font=F_PILL, fill=ACCENT)
            self.chips.append((layer, x - 20))
            x += w + gap

    def render(self, t):
        f = BG.copy()
        out = fade_out_at_end(t, self.duration)
        a = ease_out(t / 0.45) * out
        paste(f, self.eyebrow, (0, int(352 + (1 - a) * 18)), a)
        paste(f, self.title, (0, int(392 + (1 - a) * 18)), a)
        for i, (layer, x) in enumerate(self.chips):
            ca = ease_out((t - 0.35 - i * 0.12) / 0.35) * out
            paste(f, layer, (x, int(500 + (1 - ca) * 40)), ca)
        fa = ease_out((t - 1.2) / 0.5) * out
        paste(f, self.footer, (0, int(650 + (1 - fa) * 18)), fa)
        return f


# ---------------------------------------------------------------------------------------------------------------------
# STORYBOARD: edit this list to change the video. Durations are in seconds; the video length is their sum.
# Screenshot names are the PNGs written by integration_test/promo_video_capture_test.dart.
# ---------------------------------------------------------------------------------------------------------------------
SCENES = [
    Card(3.4, [
        ('fMoney', F_BIG, INK, 400),
        ('f stands for Free · Forever · Flutter · Fast', F_TAG, ACCENT, 580),
        ('See where your money goes.', F_HOOK, INK, 662),
    ]),
    Shot(2.8, 'Private by design', 'Your money stays on your device',
         'No account, no cloud, no tracking. Your data lives in a file you own.',
         [('welcome', 2.8, None)],
         rings=[((560, 522, 485, 56), 1.05, None, None)]),
    Shot(3.4, 'Multi-currency', 'Banks in any currency, side by side',
         'USD, CAD, EUR or any other currency. Each account keeps its own; totals convert to USD.',
         [('accounts', 3.4, None)],
         rings=[((1190, 152, 405, 208), 1.0, None, None)]),
    Shot(3.2, 'Every account', 'Your euro account, in euros',
         'Amounts shown the European way: €3.850,00. Switch to USD with one tap.',
         [('account_eur', 3.2, None)],
         rings=[((1448, 412, 137, 34), 1.1, None, None)]),
    Shot(5.0, 'Cash flow', 'See where your money goes',
         'Follow every dollar from income to expenses and savings. Click any category to drill in.',
         [('cash_flow', 5.0, None)],
         rings=[((612, 262, 278, 226), 0.6, 1.9, 'Income  $1.17M'),
                ((890, 234, 704, 136), 1.9, 3.2, 'Expenses  37%'),
                ((890, 356, 704, 262), 3.2, 4.65, 'Saved  63%')]),
    Shot(2.8, 'Life events', 'Your story, on your net worth',
         'Mark homes, weddings and trips, and see what each one did to your wealth.',
         [('events', 2.8, None)]),
    Shot(3.2, 'Open Banking', 'Connect your bank with Open Banking',
         'Download straight from European banks, or import OFX, QFX, QIF, CSV, Excel and PDF.',
         [('import', 3.2, None)],
         rings=[((576, 304, 448, 105), 0.5, 2.0, 'Open Banking'),
                ((576, 165, 448, 105), 2.0, None, 'OFX · QFX · QIF · CSV · Excel · PDF')]),
    Shot(3.6, 'And much more', 'Everything you need to run your money',
         'Transactions, categories, trends, budgets and investments, all in one app.',
         [('transactions', 0.72, 'Transactions'),
          ('categories', 0.72, 'Categories'),
          ('trend', 0.72, 'Trends'),
          ('budget', 0.72, 'Budgets'),
          ('investments', 0.72, 'Investments')]),
    Shot(3.2, 'Assistant', 'A bookkeeping assistant that stays private',
         'It flags what distorts your reports. Optional AI runs locally. Nothing changes until you save.',
         [('ai_assistant', 3.2, None)],
         rings=[((182, 195, 1405, 190), 1.05, None, None)]),
    Shot(4.4, 'Make it yours', 'Your colors, day or night',
         'Pick from seven theme colors, in light or dark mode. Switch anytime in Settings.',
         [('settings_theme', 1.2, None),
          ('palette_purple', 0.7, 'Purple'),
          ('palette_orange', 0.7, 'Orange'),
          ('palette_pink', 0.7, 'Pink'),
          ('dark_cash_flow', 1.1, 'Dark mode')],
         rings=[((498, 158, 268, 62), 0.25, 1.2, None)]),
    Shot(3.4, 'Multi-language', 'Speaks your language',
         'English, Français, Español and Português. Switch anytime in Settings.',
         [('language_menu', 0.9, None),
          ('locale_fr', 0.85, 'Français'),
          ('locale_es', 0.85, 'Español'),
          ('locale_pt', 0.8, 'Português')],
         rings=[((962, 382, 168, 208), 0.2, 0.9, None)]),
    Chips(3.0, 'Everywhere you are', 'Works offline on all 6 platforms',
          ['macOS', 'Windows', 'Linux', 'iOS', 'Android', 'Web'],
          'One Flutter codebase. Same app, same features, everywhere.'),
    Card(3.6, [
        ('fMoney', F_BIG, INK, 400),
        ('The Fast, Free Forever Flutter open-source app.', F_TAG, ACCENT, 580),
        ('No ads, no paywall, no gimmicks.', F_SMALL, INK, 665),
        ('money.vteam.com  ·  github.com/vteam-com/fMoney', F_SMALL, MUTED, 712),
    ], fade_out=False),
]

# ---------------------------------------------------------------------------------------------------------------------
# Render
# ---------------------------------------------------------------------------------------------------------------------
TOTAL = sum(scene.duration for scene in SCENES)


def frame_at(t):
    """Returns the video frame at t seconds, with the progress bar."""
    start = 0.0
    for scene in SCENES:
        if t < start + scene.duration or scene is SCENES[-1]:
            frame = scene.render(t - start)
            break
        start += scene.duration
    ImageDraw.Draw(frame).rectangle((0, H - 6, int(W * min(1, t / TOTAL)), H), fill=ACCENT)
    return frame


if args.preview:
    for second in args.preview.split(','):
        path = f'{args.out}_{second}.png'
        frame_at(float(second)).save(path)
        print(path)
    raise SystemExit(0)

count = int(round(TOTAL * FPS))
encoder = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24',
                            '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-',
                            '-c:v', 'libx264', '-preset', 'slow', '-crf', '18', '-pix_fmt', 'yuv420p',
                            '-movflags', '+faststart', args.out], stdin=subprocess.PIPE)
for i in range(count):
    encoder.stdin.write(frame_at(i / FPS).tobytes())
    if i % (FPS * 5) == 0:
        print(f'  {i / FPS:4.0f}s / {TOTAL:.0f}s', flush=True)
encoder.stdin.close()
if encoder.wait() != 0:
    raise SystemExit('ffmpeg failed')
print(f'{args.out}: {TOTAL:.1f} s, {W}x{H}, {FPS} fps')
