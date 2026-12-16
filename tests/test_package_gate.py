"""Release reports must identify the exact tested source and fixture."""
import json
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from package import verified_reports


class Receipt:
    def __init__(self, value):
        self.value = value

    def read_text(self, *, encoding):
        return json.dumps(self.value)


class PackageGateTest(unittest.TestCase):
    def setUp(self):
        self.hashes = {'mod/script.nut': 'current'}
        self.fixture = 'fixture'
        self.offline_sources = {'tests/run.nut': 'current'}
        self.browser_sources = {'tests/browser.cjs': 'current', 'tests/ui.cjs': 'current'}
        self.offline = Receipt({'status': 'passed', 'runtimeHashes': self.hashes,
                                'fixtureSHA256': self.fixture, 'sourceHashes': self.offline_sources})
        self.browser = Receipt({'status': 'passed', 'runtimeHashes': self.hashes,
                                'fixtureSHA256': self.fixture, 'harnessSHA256': 'harness',
                                'errors': [], 'harnessSourceHashes': self.browser_sources,
                                'completedModes': ['standalone', 'dcd', 'dcd-ne']})

    def verify(self):
        return verified_reports(self.offline, self.browser, self.hashes, self.fixture,
                                'harness', self.offline_sources, self.browser_sources)

    def test_current_reports_pass(self):
        self.assertEqual(len(self.verify()), 2)

    def test_missing_browser_modes_refused(self):
        del self.browser.value['completedModes']
        with self.assertRaisesRegex(ValueError, 'requires the full browser report'):
            self.verify()

    def test_standalone_browser_report_refused(self):
        self.browser.value['completedModes'] = ['standalone']
        with self.assertRaisesRegex(ValueError, 'requires the full browser report'):
            self.verify()

    def test_stale_runtime_refused(self):
        self.browser.value['runtimeHashes'] = {'mod/script.nut': 'old'}
        with self.assertRaisesRegex(ValueError, 'exact current runtime'):
            self.verify()

    def test_changed_fixture_refused(self):
        self.offline.value['fixtureSHA256'] = 'old'
        with self.assertRaisesRegex(ValueError, 'production fixture'):
            self.verify()

    def test_changed_browser_dependency_refused(self):
        self.browser.value['harnessSourceHashes'] = {'tests/browser.cjs': 'current', 'tests/ui.cjs': 'old'}
        with self.assertRaisesRegex(ValueError, 'Browser harness changed'):
            self.verify()


if __name__ == '__main__':
    unittest.main()
