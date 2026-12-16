"""Focused maintained browser-entry contract. Does not launch Node or a browser."""
import argparse
import json
from pathlib import Path
import sys
from contextlib import contextmanager
import unittest
from unittest.mock import patch
import uuid

ROOT = Path(__file__).resolve().parents[1]
WRAPPER = ROOT / 'tools/browser.py'
SOURCE = None


@contextmanager
def output_area():
    # Retain private output and inherit the workspace ACL on Windows.
    folder = ROOT / 'artifacts/browser-wrapper-tests' / uuid.uuid4().hex
    folder.mkdir(parents=True)
    yield folder


class BrowserWrapperContract(unittest.TestCase):
    def dispatch(self, output, providers=True):
        self.argv = [str(WRAPPER), '--node', str(ROOT / 'artifacts/fake-node.exe'),
                     '--playwright', str(ROOT / 'artifacts/fake-playwright'),
                     '--browser', str(ROOT / 'artifacts/fake-edge.exe'), '--output', str(output)]
        if providers:
            self.argv += ['--dcd-ui-root', str(ROOT / 'artifacts/frozen-dcd-ui'),
                          '--ne-ui-root', str(ROOT / 'artifacts/frozen-ne-ui')]
        with patch.object(sys, 'argv', self.argv), patch('subprocess.run') as launch:
            self.launch = launch
            text = SOURCE if SOURCE is not None else WRAPPER.read_text(encoding='utf-8')
            exec(compile(text, str(WRAPPER), 'exec'), {'__name__': '__main__', '__file__': str(WRAPPER)})
        return json.loads((output / 'config.json').read_text(encoding='utf-8'))

    def test_complete_suite_config_and_exact_dispatch(self):
        with output_area() as folder:
            output = Path(folder) / 'run'
            config = self.dispatch(output)
            self.assertIs(config.get('finalCritic'), True, 'Default entry must run the complete final critic')
            self.assertEqual(config, {
                'output': str(output.resolve()),
                'playwright': str((ROOT / 'artifacts/fake-playwright').resolve()),
                'browser': str((ROOT / 'artifacts/fake-edge.exe').resolve()),
                'dcdUIRoot': str((ROOT / 'artifacts/frozen-dcd-ui').resolve()),
                'neUIRoot': str((ROOT / 'artifacts/frozen-ne-ui').resolve()),
                'finalCritic': True,
            })
            self.launch.assert_called_once_with(
                [ROOT / 'artifacts/fake-node.exe', ROOT / 'tests/browser.cjs', output / 'config.json'],
                cwd=ROOT, check=True)

    def test_default_provider_paths_are_preserved(self):
        with output_area() as folder:
            config = self.dispatch(Path(folder) / 'run', providers=False)
            self.assertEqual(config['dcdUIRoot'], str((ROOT / '../bb-modding-dynamic-character-dossier/mod/ui/mods/dynamic_character_dossier').resolve()))
            self.assertEqual(config['neUIRoot'], str((ROOT / '../bb-modding-narrative-expansion/mod/ui/mods/narrative_expansion_stage1').resolve()))

    def test_existing_output_refuses_without_dispatch(self):
        with output_area() as folder:
            output = Path(folder)
            with self.assertRaises(FileExistsError):
                self.dispatch(output)
            self.launch.assert_not_called()
            self.assertEqual(list(output.iterdir()), [])

    def test_escaping_output_refuses_without_creation_or_dispatch(self):
        output = ROOT.parent / ('wrapper-escape-' + uuid.uuid4().hex)
        self.assertFalse(output.exists())
        with self.assertRaisesRegex(ValueError, 'Output escapes DCP'):
            self.dispatch(output)
        self.launch.assert_not_called()
        self.assertFalse(output.exists())


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--wrapper-source', type=Path, help='Private valid source for a controlled semantic regression')
    args = parser.parse_args()
    if args.wrapper_source:
        SOURCE = args.wrapper_source.read_text(encoding='utf-8')
    unittest.main(argv=[sys.argv[0]], verbosity=2)
