"""Fresh-process Ironman battle persistence, independently of post-load rescanning."""
from bb_agent_bridge.files import read,sha


def run(client,session):
    config=read(session/'session.json')
    parents=[p.parent for p in session.parent.glob('*/session.json') if sha(p)==config['resume']['parent_manifest_sha256']]
    assert len(parents)==1
    expected=read(parents[0]/'battle-after.json')
    client.call('campaign.load_native',{'Name':config['resume']['name'].removesuffix('.sav')})
    client.wait_ready(150);client.call('world.pause',{'Paused':True});client.call('audit.initialize')
    row=client.call('audit.company_record',{'UID':expected['row']['UID']});actual=client.call('audit.observe')
    assert row==expected['row']
    for key in ('Money','Roster','Account','Former','Stories'):assert actual[key]==expected['snapshot'][key],key
    for key in ('Counters','Members','Honours'):assert actual['Summary'][key]==expected['snapshot']['Summary'][key],key
    return {'schema':1,'all_passed':True,'cases':[{'case':'cold_ironman_battle_company_and_personal_ledgers','passed':True,'facts':{'native_file':config['resume']['name'],'company_record':row,'roster':actual['Roster'],'counters':actual['Summary']['Counters']}}]}
