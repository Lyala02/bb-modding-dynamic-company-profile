"""Standalone native charters, actual dog losses and saved-option isolation."""
import time
from bb_agent_bridge.files import read, write


def run(client, session):
    cases=[]
    def record(name, facts):
        cases.append({'case':name,'passed':True,'facts':facts})
        write(session/'scenario-progress.json',{'cases':cases})
    def wait(predicate,timeout=240):
        end=time.monotonic()+timeout
        while time.monotonic()<end:
            try:s=client.status()
            except (FileNotFoundError,TimeoutError):time.sleep(.3);continue
            if s.get('SettingsVisible') and not s.get('SettingsAnimating'):client.call('settings.accept_defaults')
            if s.get('Stopped'):raise RuntimeError(client.call('jobs.status'))
            if predicate(s):return s
            time.sleep(.3)
        raise TimeoutError(str(client.status()))
    def start(company):
        wait(lambda s:s['Mode']=='menu')
        client.call('campaign.start',{'Company':company,'Ironman':True,'Seed':'STANDALONE'})
        state=wait(lambda s:(s['EventVisible'] and not s['EventAnimating']) or s['Ready'])
        if state['Ready'] and not state['EventVisible']:
            # Existing bridge event isolation survives owned company switches.
            client.call('audit.event',{'ID':'event.southern_quickstart_scenario_intro'})
            wait(lambda s:s['EventVisible'] and not s['EventAnimating'])
        client.call('event.choose',{'Event':'event.southern_quickstart_scenario_intro','Index':0})
        wait(lambda s:s['Ready']);client.call('world.pause',{'Paused':True});client.call('audit.initialize');client.call('audit.standalone_isolate')
    def advance(day):
        queued=client.call('audit.standalone_wait',{'Day':day})['Queued']
        wait(lambda s:s['Ready'] and s['Day']>=day and s['Index']==s['Jobs']==queued)
        return client.call('audit.standalone_population')
    def load(name,company):
        epoch=client.status()['Epoch'];client.call('campaign.load_native',{'Name':name,'Company':company})
        wait(lambda s:s['Ready'] and s['Epoch']>epoch);client.call('world.pause',{'Paused':True});client.call('audit.initialize')
    config=read(session/'session.json');on=config['company'];off=[n for n in config['companies'] if n!=on][0]
    wait(lambda s:s['Mode']=='menu');assert client.call('audit.standalone_default',{'Enabled':True})['Default']
    start(on);initial=client.call('audit.standalone_population')
    assert initial['State']['Options']['Rivals'] and initial['PlayerUID']==1
    if len(initial['Native'])<2:assert initial['State']['Companies']['Current'] is None
    record('standalone_native_report_waits_for_complete_population',initial)
    # Native manager has a virtual-time cooldown and creates at most one party.
    # Advance actual game time; never patch its clock or create fake mercenaries.
    advance(2);initial=advance(3)
    assert len(initial['Native'])>=2 and initial['State']['Companies']['Current'] is not None
    uids=[r['UID'] for r in initial['Native']];assert len(set(uids))==len(uids) and all(u>1 for u in uids)
    record('standalone_native_population_player_and_independent_company_uids',initial)
    reads=client.call('audit.standalone_reads');assert reads['Before']==reads['After']
    record('standalone_repeated_queries_do_not_mutate_registry_dates_or_lifetime',{'reads':40})
    at35=advance(35)
    live=at35['State']['Rows'];assert all(live[k]['Charter']['State']=='live' for k in ('pale_sashes','iron_measure','cinder_hounds'))
    assert live['red_account']['Charter']['State']=='pending'
    assert len(live['cinder_hounds']['Troops'])==16 and sum(t['Script'].endswith('cinder_dog') for t in live['cinder_hounds']['Troops'])==2
    record('standalone_actual_charter_schedule_and_native_troops',at35)
    before=client.call('audit.standalone_snapshot');name=client.call('campaign.autosave')['Name'];time.sleep(3)
    load(name,on);restored=client.call('audit.standalone_snapshot')
    assert restored['Rows']==before['Rows'] and restored['Companies']==before['Companies']
    record('standalone_native_charter_controller_targets_troops_identity_reload',restored['Rows'])
    fight=client.call('audit.standalone_dog_battle');wait(lambda s:s['Mode']=='tactical')
    wait(lambda s:client.call('audit.standalone_fight_phase')==1)
    write(session/'review-dog-battle.json',{'surface':'Actual standalone Cinder Hounds dog-loss/withdrawal battle'})
    print('REVIEW dog-battle',flush=True);end=time.monotonic()+900
    while not (session/'review-dog-battle-ack.json').exists():
        if time.monotonic()>end:raise TimeoutError('Native screenshot not acknowledged')
        time.sleep(.3)
    client.call('audit.standalone_fight_finish');wait(lambda s:s['Ready'] and s['Mode']=='world')
    result=client.call('audit.standalone_dog_result')
    assert result['Alive'] and result['UID']==fight['UID'] and result['State']=='live' and not result['Credit']
    assert result['DogsKilled']==2 and result['DogsRemaining']==0 and result['After']==result['Before']-2 and result['SurvivorObjectsRetained']
    assert result['AfterScore']==result['BeforeScore']
    assert result['AfterCounters']['withdrawals']==result['BeforeCounters']['withdrawals']+1
    record('standalone_actual_dog_losses_withdrawal_no_credit_and_exact_survivors',result)
    early=client.call('audit.standalone_arrival');assert early['After']==early['Before'] and early['UsedDogs']==0
    record('standalone_native_hire_order_spawn_grace',early)
    advance(42);hired=client.call('audit.standalone_arrival')
    assert hired['After']==hired['Before']+2 and hired['UsedDogs']==2 and hired['UsedHumans']==0 and hired['Retained'] and hired['Consumed']
    record('standalone_native_hire_order_dog_reserves_and_retained_humans',hired)
    duplicate=client.call('audit.standalone_arrival');assert duplicate['After']==duplicate['Before'] and duplicate['UsedDogs']==2
    record('standalone_duplicate_arrival_no_reserve_or_troop_duplication',duplicate)
    on_state=client.call('audit.standalone_snapshot');name=client.call('campaign.autosave')['Name'];time.sleep(3)
    changed=client.call('audit.standalone_default',{'Enabled':False});assert not changed['Default'] and changed['Saved']
    record('changing_msu_new_campaign_default_does_not_change_current_saved_choice',changed)
    load(name,on);assert client.call('audit.standalone_snapshot')['Options']['Rivals']
    record('native_load_saved_rivals_on_after_default_off',{'name':name})
    client.call('campaign.exit');start(off);disabled=client.call('audit.standalone_population')
    assert not disabled['State']['Options']['Rivals'] and all(r['Charter']['State']=='disabled' for r in disabled['State']['Rows'].values())
    record('new_native_campaign_uses_off_default_without_changing_old_owner',disabled)
    off_name=client.call('campaign.autosave')['Name'];time.sleep(3)
    client.call('audit.standalone_default',{'Enabled':True});load(off_name,off)
    assert not client.call('audit.standalone_snapshot')['Options']['Rivals']
    record('native_load_saved_rivals_off_after_default_on',{'name':off_name})
    load(name,on);final=client.call('audit.standalone_snapshot')
    assert final['Rows']==on_state['Rows'] and final['Counters']==on_state['Counters']
    record('native_on_off_on_company_isolation_retains_charter_losses_and_reserves',final['Rows'])
    write(session/'standalone-final.json',{'Name':name,'Company':on,'Rows':final['Rows'],'Counters':final['Counters']})
    return {'schema':1,'all_passed':True,'cases':cases,'fixtures':'Accelerated native calendar with upkeep resources; actual world mercenary manager, source charters and native order callbacks. Native positions/relations supplied, AI paused and dogs killed through native callbacks; real withdrawal/cleanup. Not natural pacing or combat balance.'}
