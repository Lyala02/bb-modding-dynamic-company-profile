"""Actual Ironman battle checkpoint, including independent native observations."""
import time
from bb_agent_bridge.files import write
from bb_agent_bridge.client import ActionError


def run(client,session):
    cases=[]
    def record(name,facts):
        cases.append({'case':name,'passed':True,'facts':facts});write(session/'scenario-progress.json',{'cases':cases})
    def wait(predicate,timeout=150):
        end=time.monotonic()+timeout
        while time.monotonic()<end:
            try:s=client.status()
            except (TimeoutError,FileNotFoundError):
                time.sleep(.3);continue
            if s.get('SettingsVisible') and not s.get('SettingsAnimating'):client.call('settings.accept_defaults')
            if s.get('Stopped'):raise RuntimeError(client.call('jobs.status'))
            if predicate(s):return s
            time.sleep(.3)
        raise TimeoutError(str(client.status()))
    wait(lambda s:s['Mode']=='menu')
    client.call('campaign.start',{'Ironman':True,'Seed':'AUDITIRON'})
    wait(lambda s:s['EventVisible'] and not s['EventAnimating'])
    client.call('event.choose',{'Event':'event.southern_quickstart_scenario_intro','Index':0})
    wait(lambda s:s['Ready']);client.call('world.pause',{'Paused':True});client.call('audit.initialize')
    initial=client.call('audit.observe');assert initial['Ironman']
    battle=client.call('audit.battle_start');wait(lambda s:s['Mode']=='tactical')
    wait(lambda s:client.call('audit.battle_status')['Phase']==1)
    try:
        paused=client.call('world.pause',{'Paused':True})
        pause_result={'returned':paused}
    except ActionError as error:
        pause_result={'error':str(error)}
    record('bridge_tactical_world_pause_observation',pause_result)
    write(session/'review-now.json',{'surface':'Ironman native allied-company battle','ack':'review-ack.json'})
    end=time.monotonic()+150
    while not (session/'review-ack.json').exists():
        if time.monotonic()>end:raise TimeoutError('Screenshot review not acknowledged')
        time.sleep(.3)
    client.call('audit.battle_finish');wait(lambda s:s['Ready'] and s['Mode']=='world')
    after=client.call('audit.observe');row=client.call('audit.company_record',{'UID':battle['UID']})
    assert after['Summary']['Counters']['battles']==initial['Summary']['Counters']['battles']+1
    assert row['Status']=='active' and row['Score']==battle['Before']['Score']+25
    native=client.status()['NativeSave'];time.sleep(3)
    write(session/'battle-after.json',{'row':row,'snapshot':after,'native':native})
    record('native_surviving_company_battle_estimate',{'before':battle,'after':row})
    epoch=client.status()['Epoch'];client.call('campaign.load_native',{'Name':native})
    wait(lambda s:s['Ready'] and s['Epoch']>epoch)
    loaded=client.call('audit.company_record',{'UID':battle['UID']})
    write(session/'battle-loaded.json',loaded)
    assert loaded==row,{'before_load':row,'from_actual_engine_autosave':loaded}
    record('ironman_surviving_company_estimate_in_actual_engine_checkpoint',loaded)
    return {'schema':1,'all_passed':True,'cases':cases,'fixtures':'Owned native parties, controlled participation and forced hostile death. No combat-balance claim.'}
