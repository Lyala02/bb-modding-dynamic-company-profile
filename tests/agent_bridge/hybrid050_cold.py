"""Independent cold continuation of the exact hybrid Final checkpoint."""
import hashlib,time
from pathlib import Path
from bb_agent_bridge.files import read


def run(client, session):
    config = read(session / 'session.json')
    path = Path(config['hybrid050_expected'])
    assert hashlib.sha256(path.read_bytes()).hexdigest() == config['hybrid050_expected_sha256']
    expected = read(path)
    deadline = time.monotonic() + 1200
    while not (session / 'review-00-menu-ack.json').exists():
        if time.monotonic() > deadline:
            raise TimeoutError('Cold menu placement missing')
        time.sleep(.25)
    assert read(session / 'review-00-menu-ack.json')['verified'] is True
    epoch = client.status()['Epoch']
    client.call('campaign.load', {'Suffix': 'Final'})
    client.wait_ready(timeout=240, after_epoch=epoch)
    client.call('world.pause', {'Paused': True})
    client.call('hybrid050.initialize')
    client.call('preview050.arm', {'ConfirmDisposable': True})
    actual = client.call('hybrid050.snapshot')
    fields = ('Ventures', 'CompanyData', 'LedgerDigest', 'Physical', 'Native', 'Charters')
    assert {k: actual[k] for k in fields} == {k: expected[k] for k in fields}, {'expected': expected, 'actual': actual}
    assert len({r['NativeID'] for r in actual['Physical']}) <= 2
    probe = client.call('preview050.company_probe')
    return {'schema': 1, 'all_passed': True, 'cases': [
        {'case': 'independent_cold_company_bindings_economy_roster_orders', 'passed': True,
         'facts': {'LedgerDigest': actual['LedgerDigest'], 'Physical': actual['Physical']}},
        {'case': 'cold_published_reports_and_unicode_company_history', 'passed': True, 'facts': probe}],
        'fixtures': 'Exact owned native checkpoint in a new process; original warm calendar/setup remains declared. No natural balance or unsupported composition acceptance.'}
