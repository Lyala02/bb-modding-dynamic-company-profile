"""Export generated honour centres with unchanged DCD frames; requires Pillow."""
import argparse
import hashlib
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'assets-source/honours-0.11.1'
OUTPUT = ROOT / 'mod/gfx/ui/mods/dynamic_company_profile/honours'
TIERS = dict(first_victory='common', ten_victories='notable', five_streak='notable',
             ten_contracts='notable', thirty_days='common', twelve_members='common',
             top_three='renowned', unique_lead='legendary', rival_defeated='renowned')


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def export(id_, tier):
    with Image.open(SOURCE / 'centres' / (id_ + '.png')) as opened:
        if opened.mode != 'RGBA' or opened.width != opened.height or opened.width < 256:
            raise ValueError('Expected a square transparent RGBA master: ' + id_)
        centre = opened.copy()
    alpha = centre.getchannel('A')
    bounds = alpha.point(lambda x: 255 if x >= 8 else 0).getbbox()
    raw = alpha.getbbox()
    if bounds is None or raw is None or alpha.getextrema()[0] != 0 or min(bounds[0], bounds[1], centre.width - bounds[2], centre.height - bounds[3]) < 1:
        raise ValueError('Master must have transparent padding around the readable art: ' + id_)
    # The 44px wood disc overlaps the inner edge of the existing 50px frame.
    # Premultiplied alpha avoids colored fringes; retain faint edge pixels.
    scale = 44 / max(bounds[2] - bounds[0], bounds[3] - bounds[1])
    pad = centre.width // 2
    padded = Image.new('RGBA', (centre.width + 2 * pad, centre.height + 2 * pad))
    padded.paste(centre, (pad, pad))
    cx, cy = (bounds[0] + bounds[2]) / 2 + pad, (bounds[1] + bounds[3]) / 2 + pad
    half = 56 / (2 * scale)
    canvas = padded.convert('RGBa').resize((56, 56), Image.Resampling.LANCZOS,
                                         box=(cx - half, cy - half, cx + half, cy + half)).convert('RGBA')
    frame_path = ROOT / 'mod/gfx/ui/mods/dynamic_company_profile/frames' / (tier + '.png')
    frame = Image.open(frame_path).convert('RGBA')
    if frame.size != (56, 56):
        raise ValueError('Unexpected frame geometry')
    canvas = Image.alpha_composite(canvas, frame)
    a = canvas.getchannel('A')
    visible = a.point(lambda x: 255 if x >= 8 else 0).getbbox()
    if min(visible[0], visible[1], 56 - visible[2], 56 - visible[3]) < 3:
        raise ValueError('Medal needs at least 3px clear margin: ' + id_)
    return canvas


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--build', action='store_true', help='Write deterministic 56px game assets')
    args = parser.parse_args()
    manifest = json.loads((SOURCE / 'manifest.json').read_text('utf8'))
    frames = json.loads((ROOT / 'assets-source/frames.json').read_text('utf8'))
    for row in frames['frames']:
        if sha(ROOT / row['path']) != row['sha256']:
            raise ValueError('Approved frame changed')
    if set(manifest['assets']) != set(TIERS):
        raise ValueError('Honour set is incomplete')
    generated = {id_: export(id_, tier) for id_, tier in TIERS.items()}
    if args.build:
        OUTPUT.mkdir(parents=True, exist_ok=True)
        for id_, image in generated.items():
            image.save(OUTPUT / (id_ + '.png'))
    for id_, expected in generated.items():
        row = manifest['assets'][id_]
        if row['tier'].lower() != TIERS[id_] or sha(ROOT / row['master']) != row['masterSHA256']:
            raise ValueError('Master/provenance mismatch: ' + id_)
        with Image.open(ROOT / row['output']) as actual:
            if actual.mode != 'RGBA' or actual.size != (56, 56) or actual.tobytes() != expected.tobytes():
                raise ValueError('Output does not match its master/frame: ' + id_)
        if row.get('outputSHA256') and sha(ROOT / row['output']) != row['outputSHA256']:
            raise ValueError('Output hash changed: ' + id_)
    print('PASS 9 transparent 56px honour assets; 5 exact approved frames')


if __name__ == '__main__':
    main()
