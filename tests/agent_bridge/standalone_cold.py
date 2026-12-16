"""Cold continuation of actual standalone charter losses and native hire reserves."""
from bb_agent_bridge.files import read,sha


def run(client,session):
    config=read(session/'session.json')
    parents=[p.parent for p in session.parent.glob('*/session.json') if sha(p)==config['resume']['parent_manifest_sha256']]
    assert len(parents)==1
    expected=read(parents[0]/'standalone-final.json')
    client.call('campaign.load_native',{'Name':expected['Name'],'Company':expected['Company']})
    client.wait_ready(150);client.call('world.pause',{'Paused':True});client.call('audit.initialize')
    actual=client.call('audit.standalone_snapshot')
    assert actual['Rows']==expected['Rows'] and actual['Counters']==expected['Counters']
    assert actual['Options']['Rivals']
    return {'schema':1,'all_passed':True,'cases':[{'case':'cold_standalone_charter_dog_loss_reserves_troops_controller_and_saved_choice','passed':True,'facts':actual['Rows']}]}
