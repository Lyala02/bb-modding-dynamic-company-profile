"""Fresh-process continuation of the actual native save-protection checkpoint."""
from bb_agent_bridge.files import read, sha


def run(client, session):
    config = read(session / 'session.json')
    parents = [p.parent for p in session.parent.glob('*/session.json')
               if sha(p) == config['resume']['parent_manifest_sha256']]
    assert len(parents) == 1
    expected = read(parents[0] / 'expected-integrity-cold.json')
    client.call('campaign.load_native', {'Name': expected['Name']})
    client.wait_ready(150)
    client.call('world.pause', {'Paused': True})
    client.call('audit.initialize')
    actual = client.call('audit.observe')
    assert all(actual[k] == v for k, v in expected['Values'].items())
    assert actual['Summary']['Counters'] == expected['Counters']
    return {'schema': 1, 'all_passed': True, 'cases': [
        {'case': 'cold_native_file_after_company_living_and_archive_save_refusals',
         'passed': True, 'facts': {'Compared': list(expected['Values']) + ['Summary.Counters']}}
    ]}
