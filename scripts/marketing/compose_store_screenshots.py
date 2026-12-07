#!/usr/bin/env python3
"""Compose real Flutter UI captures into localized, opaque store artwork.

Requires Pillow. No UI elements or device chrome are invented by this composer.
"""
from concurrent.futures import ProcessPoolExecutor
import json
import os
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'store-listings/_screenshots-source'
PROFILES = {
    'windows': (3840, 2160), 'macos': (2880, 1800), 'linux': (2560, 1440),
    'ios-iphone': (2622, 1206), 'ios-ipad': (2752, 2064),
    'android-phone': (1920, 1080), 'android-tablet': (2560, 1440),
}
COPY = json.loads((Path(__file__).with_name('screenshot_copy.json')).read_text(encoding='utf-8'))


def font(size, language, bold=False):
    name = 'NotoSansSC.ttf' if language in ('zh-CN', 'zh-TW', 'ja-JP') else f'MarkerSans-{"Bold" if bold else "Regular"}.ttf'
    if language == 'ko-KR':
        name = 'NotoSansKR.ttf'
    return ImageFont.truetype(str(ROOT / 'assets/fonts' / name), size)


def background(size, dark):
    w, h = size
    # Render a low-resolution continuous field, then interpolate to avoid bands.
    image = Image.new('RGB', (480, 320))
    pixels = image.load()
    for y in range(320):
        for x in range(480):
            u, v = x / 479, y / 319
            glow = max(0, 1 - ((u - .86) ** 2 + (v - .75) ** 2) / .8)
            if dark:
                pixels[x, y] = (int(13 + 5 * glow), int(26 + 29 * glow), int(27 + 27 * glow))
            else:
                pixels[x, y] = (int(249 - 22 * glow), int(251 - 5 * glow), int(249 - 6 * glow))
    image = image.resize((w, h), Image.Resampling.BICUBIC).convert('RGBA')
    # Quiet cyan orbital geometry frames the real app without covering its UI.
    ornament = Image.new('RGBA', (w, h))
    pen = ImageDraw.Draw(ornament)
    for radius in (.24, .34, .45):
        r = int(w * radius)
        cx, cy = int(w * .87), int(h * .13)
        pen.ellipse((cx-r, cy-r, cx+r, cy+r), outline=(65, 194, 196, 36 if dark else 25), width=max(1, w//1400))
    image = Image.alpha_composite(image, ornament)
    return image


def compose(source, profile, language, index):
    path = OUT / 'artwork' / profile / language / source.name
    if os.environ.get('MARKER_COMPOSE_ONLY_MISSING') and path.exists():
        return path
    w, h = PROFILES[profile]
    dark = index == 1
    image = background((w, h), dark)
    draw = ImageDraw.Draw(image)
    ink = '#f3f7f4' if dark else '#163935'
    secondary = '#b5cfca' if dark else '#536e68'
    accent = '#75d9ce' if dark else '#087f82'
    left = int(w * .065)
    scale = h / 1800
    label_font = font(max(18, int(25 * scale)), 'en-US', True)
    title_font = font(int(82 * scale), language, True)
    subtitle_font = font(int(30 * scale), language)
    title, subtitle = COPY[language][index]
    while draw.textbbox((0, 0), title, font=title_font)[2] > w - 2 * left:
        title_font = font(title_font.size - 2, language, True)
    while draw.textbbox((0, 0), subtitle, font=subtitle_font)[2] > w - 2 * left:
        subtitle_font = font(subtitle_font.size - 1, language)
    label = 'MARKER DOCUMENT' if profile == 'windows' else 'MARKER'
    icon_size = int(42 * scale)
    icon = Image.open(ROOT / f'assets/branding/marker-{"dark" if dark else "light"}.png').convert('RGBA')
    icon.thumbnail((icon_size, icon_size), Image.Resampling.LANCZOS)
    image.alpha_composite(icon, (left, int(h * .032)))
    draw.text((left + icon_size + int(14 * scale), int(h * .035)), label, font=label_font, fill=accent)
    draw.text((left, int(h * .068)), title, font=title_font, fill=ink,
              stroke_width=1 if language in ('zh-CN', 'zh-TW', 'ja-JP') else 0)
    draw.text((left + 2, int(h * .132)), subtitle, font=subtitle_font, fill=secondary)
    # Capability labels are outside the screenshot, never simulated controls.
    tags = ['Markdown', 'Mermaid', 'LaTeX', 'PDF · PNG · HTML']
    tag_font = font(max(12, int(15 * scale)), 'en-US')
    cursor = int(w * .43)
    for tag in tags:
        tw = draw.textbbox((0, 0), tag, font=tag_font)[2]
        if cursor + tw + int(26 * scale) > int(w * .85):
            break
        ty = int(h * .038)
        draw.rounded_rectangle((cursor, ty-int(4*scale), cursor+tw+int(20*scale), ty+int(25*scale)), radius=int(12*scale), fill='#204849' if dark else '#e0f3f1', outline='#376d6e' if dark else '#b6dbd7')
        draw.text((cursor+int(10*scale), ty), tag, font=tag_font, fill=accent)
        cursor += tw + int(31 * scale)
    page_font = font(int(24 * scale), 'en-US')
    page = f'{index + 1:02d} / 04'
    bbox = draw.textbbox((0, 0), page, font=page_font)
    draw.text((w - left - bbox[2], int(h * .037)), page, font=page_font, fill=secondary)
    raw = Image.open(source).convert('RGBA')
    # Fit the complete UI; never crop, stretch or paint over application content.
    max_w, max_h = int(w * .91), int(h * .79)
    ratio = min(max_w / raw.width, max_h / raw.height)
    app = raw.resize((round(raw.width * ratio), round(raw.height * ratio)), Image.Resampling.LANCZOS)
    x, y = (w - app.width) // 2, int(h * .19)
    if y + app.height > h - int(h * .02):
        y = h - int(h * .02) - app.height
    radius = int(15 * scale)
    shadow = Image.new('RGBA', (w, h))
    ImageDraw.Draw(shadow).rounded_rectangle((x, y + 15, x + app.width, y + app.height + 15),
                                             radius=radius, fill=(0, 30, 25, 52 if not dark else 110))
    image = Image.alpha_composite(image, shadow.filter(ImageFilter.GaussianBlur(int(28 * scale))))
    mask = Image.new('L', app.size)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, app.width - 1, app.height - 1), radius=radius, fill=255)
    image.paste(app, (x, y), mask)
    ImageDraw.Draw(image).rounded_rectangle((x, y, x + app.width, y + app.height), radius=radius,
                                            outline=(122, 161, 151, 100), width=max(1, round(scale)))
    path = OUT / 'artwork' / profile / language / source.name
    path.parent.mkdir(parents=True, exist_ok=True)
    image.convert('RGB').save(path, compress_level=4)
    return path


def main():
    records = []
    jobs = []
    for profile, dimensions in PROFILES.items():
        for language in COPY:
            for index, source in enumerate(sorted((OUT / 'raw' / profile / language).glob('*.png'))):
                if index >= 4:
                    break
                with Image.open(source) as raw:
                    if raw.mode != 'RGB':
                        raw.convert('RGB').save(source, compress_level=4)
                path = OUT / 'artwork' / profile / language / source.name
                if not os.environ.get('MARKER_COMPOSE_PROFILE') or os.environ['MARKER_COMPOSE_PROFILE'] == profile:
                    jobs.append((source, profile, language, index))
                records.append({'path': str(path.relative_to(OUT)), 'size': dimensions,
                                'source': str(source.relative_to(OUT)), 'capture': 'actual-flutter-offscreen-platform-layout'})
    with ProcessPoolExecutor(max_workers=4) as pool:
        futures = [pool.submit(compose, *job) for job in jobs]
        for future in futures:
            future.result()
    (OUT / 'manifest.json').write_text(json.dumps(records, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    # A compact visual index for review, separate from uploadable screenshots.
    cards = []
    for record in records:
        path = OUT / record['path']
        if '/zh-CN/' not in record['path']:
            continue
        shot = Image.open(path)
        shot.thumbnail((600, 380))
        card = Image.new('RGB', (640, 430), '#edf3ef')
        card.paste(shot, ((640 - shot.width) // 2, 12))
        ImageDraw.Draw(card).text((20, 395), record['path'].split('/')[1] + ' / ' + path.stem,
                                  font=font(18, 'en-US'), fill='#244a42')
        cards.append(card)
    sheet = Image.new('RGB', (640 * 4, 430 * (len(cards) // 4)), '#edf3ef')
    for i, card in enumerate(cards):
        sheet.paste(card, ((i % 4) * 640, (i // 4) * 430))
    sheet.save(OUT / 'contact-sheet.jpg', quality=92)
    print(f'Created {len(records)} store artwork PNGs and a review contact sheet.')


if __name__ == '__main__':
    main()
