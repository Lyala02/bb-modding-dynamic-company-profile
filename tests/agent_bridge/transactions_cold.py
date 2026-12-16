"""Cold load of the actual final Ironman contract/fault checkpoint."""
from bb_agent_bridge.files import read,sha


def run(client,session):
    config=read(session/'session.json')
    parents=[p.parent for p in session.parent.glob('*/session.json') if sha(p)==config['resume']['parent_manifest_sha256']]
    assert len(parents)==1
    expected=read(parents[0]/'expected-cold.json')
    epoch=client.status()['Epoch']
    client.call('campaign.load_native',{'Name':config['resume']['name'].removesuffix('.sav')})
    client.wait_ready(150,after_epoch=epoch);client.call('world.pause',{'Paused':True});client.call('audit.initialize')
    actual=client.call('audit.observe')
    for key in ('Name','Money','Ironman','Roster','Account','Former','Stories'):assert actual[key]==expected[key],key
    for key in ('Counters','Members','Honours'):assert actual['Summary'][key]==expected['Summary'][key],key
    return {'schema':1,'all_passed':True,'cases':[{'case':'cold_ironman_contracts_and_native_transaction_guards','passed':True,'facts':{'file':config['resume']['name'],'money':actual['Money'],'counters':actual['Summary']['Counters'],'balance':actual['Account']['Balance'],'roster':actual['Roster']}}]}
