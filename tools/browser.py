"""Run the standalone UI or full coexistence checks in local headless Chromium."""
import argparse
import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--node', type=Path, required=True, help='Path to the Node executable')
    parser.add_argument('--playwright', type=Path, required=True, help='Path to the installed Playwright module directory')
    parser.add_argument('--browser', type=Path, required=True, help='Path to the Chromium executable')
    parser.add_argument('--dcd-ui-root', type=Path, help='Dossier mod/ui/mods/dynamic_character_dossier directory')
    parser.add_argument('--ne-ui-root', type=Path, help='Narrative Expansion mod/ui/mods/narrative_expansion_stage1 directory')
    parser.add_argument('--output', type=Path, required=True, help='Fresh directory under artifacts/')
    args = parser.parse_args()
    if bool(args.dcd_ui_root) != bool(args.ne_ui_root):
        parser.error('Supply both companion UI roots for release qualification, or omit both for standalone checks')
    inputs = {
        'Node executable': args.node,
        'Playwright module': args.playwright / 'package.json',
        'Chromium executable': args.browser,
        'Production fixture (run tools/validate.py first)': ROOT / 'artifacts/fixture.json',
        'Native UI reference (run tools/research.py first)': ROOT / 'artifacts/reference/vanilla/ui/globals.css',
    }
    if args.dcd_ui_root:
        inputs['Dossier UI'] = args.dcd_ui_root / 'dossier.js'
        inputs['Narrative Expansion UI'] = args.ne_ui_root / 'echo_markers.js'
    for label, path in inputs.items():
        if not path.is_file():
            parser.error(f'{label} not found: {path}')
    out = args.output.resolve()
    if not out.is_relative_to(ROOT / 'artifacts') or out.exists():
        parser.error('Use a fresh output directory under artifacts/')
    out.mkdir(parents=True)
    settings = {'output': str(out), 'playwright': str(args.playwright.resolve()),
                'browser': str(args.browser.resolve()), 'standalone': not args.dcd_ui_root, 'finalCritic': True}
    if args.dcd_ui_root:
        settings.update(dcdUIRoot=str(args.dcd_ui_root.resolve()), neUIRoot=str(args.ne_ui_root.resolve()))
    config = out / 'config.json'
    config.write_text(json.dumps(settings, indent=2) + '\n', encoding='utf-8')
    subprocess.run([args.node.resolve(), ROOT / 'tests/browser.cjs', config], cwd=ROOT, check=True)


if __name__ == '__main__':
    main()
