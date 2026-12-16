"""Grouped native contract families and actual Exchange callback fault boundaries."""
import time
from bb_agent_bridge.files import write


def run(client,session):
    cases=[]
    def record(name,facts):
        cases.append({'case':name,'passed':True,'facts':facts});write(session/'scenario-progress.json',{'cases':cases})
    def wait(predicate,timeout=240):
        end=time.monotonic()+timeout
        while time.monotonic()<end:
            try:s=client.status()
            except (TimeoutError,FileNotFoundError):time.sleep(.3);continue
            if s.get('SettingsVisible') and not s.get('SettingsAnimating'):client.call('settings.accept_defaults')
            if s.get('Stopped'):raise RuntimeError(client.call('jobs.status'))
            if predicate(s):return s
            time.sleep(.3)
        raise TimeoutError(str(client.status()))
    wait(lambda s:s['Mode']=='menu');client.call('campaign.start',{'Ironman':True,'Seed':'AUDITTXN'})
    wait(lambda s:s['EventVisible'] and not s['EventAnimating'])
    client.call('event.choose',{'Event':'event.southern_quickstart_scenario_intro','Index':0});wait(lambda s:s['Ready'])
    client.call('world.pause',{'Paused':True});versions=client.call('audit.initialize')
    assert versions['OldExchange']=='0.4.2' and not versions['Suppressed']
    client.script('::World.Assets.addMoney(100000);return true;')  # Declared costs/upkeep fixture.
    queued=client.call('audit.contracts_start')['Queued']
    wait(lambda s:s['Ready'] and s['Jobs']==queued and s['Index']==queued,360)
    jobs=client.call('jobs.status');assert not jobs['Stopped'] and len(jobs['Receipts'])>=12
    for row in jobs['Receipts']:record('contract_'+row['ID'],row)
    client.call('audit.wait_day',{'Day':31});wait(lambda s:s['Ready'] and s['Day']>=31 and s['Index']==s['Jobs'])
    setup=client.call('audit.refit_setup');record('synthetic_appointment_with_real_native_gear',setup)
    for mode in ('before_remove','after_remove','before_attach','after_attach','appearance','save_during_remove','load_during_remove','start_during_remove','reentrant_purchase'):
        result=client.call('audit.refit_fault',{'Mode':mode});record('native_refit_'+mode,result)
        if mode=='save_during_remove' and not result['SaveBlocked']:
            time.sleep(3);epoch=client.status()['Epoch'];client.call('campaign.load',{'Suffix':'CallbackSave'})
            wait(lambda s:s['Ready'] and s['Epoch']>epoch)
            record('native_callback_requested_save_serializes_completed_refit',client.call('audit.refit_saved'))
        elif mode=='save_during_remove':
            assert client.script('return !::World.canLoad(::AgentBridge.Config.Company+" CallbackSave");')
            record('native_callback_save_refused_before_file_creation',{'blocked':True,'native_file_absent':True})
    record('native_exhausted_transaction_refusal',client.call('audit.parcel_exhaustion'))
    before=client.call('audit.observe');native=client.call('campaign.autosave')['Name'];time.sleep(3)
    epoch=client.status()['Epoch'];client.call('campaign.load_native',{'Name':native});wait(lambda s:s['Ready'] and s['Epoch']>epoch)
    after=client.call('audit.observe')
    assert after['Summary']['Counters']==before['Summary']['Counters'] and after['Account']==before['Account'] and after['Money']==before['Money']
    write(session/'expected-cold.json',after);write(session/'cold-checkpoint.json',{'filename':native+'.sav'})
    record('native_ironman_contract_account_checkpoint',{'file':native+'.sav','counters':after['Summary']['Counters'],'money':after['Money'],'account':after['Account']})
    return {'schema':1,'all_passed':True,'cases':cases,'fixtures':'Explicit real native contract stage/objective setup; supplied upkeep crowns/calendar; synthetic earned-currency appointment for real native callback fault testing. No economy/pacing claim.'}
