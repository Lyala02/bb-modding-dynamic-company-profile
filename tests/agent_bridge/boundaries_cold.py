"""Actual cold deserialization of the maximum synthetic account checkpoint."""
import time
from bb_agent_bridge.files import read,sha,write


def run(client,session):
    config=read(session/'session.json');matches=[p.parent for p in session.parent.glob('*/session.json') if sha(p)==config['resume']['parent_manifest_sha256']]
    assert len(matches)==1
    parent=matches[0];expected=read(parent/'expected-cold.json');report=read(parent/'scenario-report.json')
    fixture=next(row['facts'] for row in report['cases'] if row['case']=='native_maximum_owned_account_envelope_fixture')
    client.call('campaign.load',{'Suffix':'Pressure'});client.wait_ready(120);client.call('world.pause',{'Paused':True});client.call('audit.initialize')
    client.script('::AgentBridge.SuppressAutosaves=true;return true;')
    actual=client.call('audit.observe');raw=client.script('return ::OldExchangeRuntime.Store.capture().Raw;')
    assert raw==fixture['Raw'] and actual['Account']['ReceiptCount']==8 and actual['Account']['ReportCount']==4
    for key in ('Money','Roster','Former','Stories'):
        assert actual[key]==expected[key],key
    for key in ('Counters','Members','Honours'):
        assert actual['Summary'][key]==expected['Summary'][key],key
    assert client.call('audit.pressure_replay')['Accepted'] is False
    assert any('trait.ne_uncounted' in row['Traits'] or row['Name'].startswith('Konrad') for row in actual['Roster'])
    write(session/'review-now.json',{'surface':'Cold pressure checkpoint','seconds':20});print('REVIEW cold pressure checkpoint',flush=True);time.sleep(20)
    return {'schema':1,'all_passed':True,'cases':[{'case':'fresh_process_maximum_envelope_and_pruned_keys','passed':True,'facts':{'bytes':len(raw),'receipts':8,'reports':4,'native_roster':actual['Roster'],'counters':actual['Summary']['Counters']}}],'fixture':'Synthetic account envelope, not earned Tallies or economy acceptance.'}
