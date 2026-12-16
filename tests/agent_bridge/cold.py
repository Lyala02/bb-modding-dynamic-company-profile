"""Fresh-process comparison of the actual engine-created Ironman checkpoint."""
import time
from bb_agent_bridge.files import read,sha,write


def run(client,session):
    config=read(session/'session.json')
    matches=[p.parent for p in session.parent.glob('*/session.json') if sha(p)==config['resume']['parent_manifest_sha256']]
    assert len(matches)==1
    expected=read(matches[0]/'expected-cold.json')
    name=config['resume']['name'].removesuffix('.sav')
    client.call('campaign.load_native',{'Name':name})
    client.wait_ready(100);client.call('world.pause',{'Paused':True});client.call('audit.initialize')
    actual=client.call('audit.observe')
    for key in ('Name','Money','Ironman','Roster','Account','Former','NECompleted','NEStatus','Stories'):
        assert actual[key]==expected[key],key
    for key in ('Counters','Members','Honours'):
        assert actual['Summary'][key]==expected['Summary'][key],key
    assert actual['Ironman'] and actual['MoneyType']=='float' and actual['Account']['Balance']==4 and actual['Former']==1
    write(session/'review-now.json',{'surface':'Cold-loaded Ironman four-mod world','seconds':15});time.sleep(15)
    return {'schema':1,'all_passed':True,'cases':[{'case':'fresh_process_actual_ironman_transaction_persistence','passed':True,'facts':actual}]}
