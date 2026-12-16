"""Four normal packages, one disposable Ironman batch through the shared SDK.

Placement, accelerated days/food/mood and public provider entries are fixtures.
No saved company/economy counters or Tallies are assigned by this driver.
"""
import time
from bb_agent_bridge.files import write


def run(client, session):
    cases=[]
    def record(name,facts):
        cases.append({'case':name,'passed':True,'facts':facts})
        write(session/'scenario-progress.json',{'cases':cases})
    def wait(test,timeout=100):
        end=time.monotonic()+timeout
        while time.monotonic()<end:
            try:
                state=client.status()
                if state.get('SettingsVisible') and not state.get('SettingsAnimating'):client.call('settings.accept_defaults')
                if test(state):return state
            except (FileNotFoundError,TimeoutError):pass
            time.sleep(.3)
        raise TimeoutError('Native state did not settle: '+str(client.status()))
    def ready():return wait(lambda s:s['Ready'])
    def event(ident,choices):
        assert client.call('audit.event',{'ID':ident})['Requested']
        for choice in choices:
            wait(lambda s:s['EventID']==ident and s['EventVisible'] and not s['EventAnimating'])
            shown=client.call('event.inspect');index=choice
            if isinstance(choice,str):
                index=client.call('audit.choice_index',{'ID':choice})
            client.call('event.choose',{'Event':ident,'Index':index});time.sleep(1)
        ready();client.call('world.pause',{'Paused':True})
    client.call('campaign.start',{'Ironman':True,'Seed':18427})
    wait(lambda s:s['EventID']=='event.southern_quickstart_scenario_intro' and s['EventVisible'] and not s['EventAnimating'])
    client.call('event.choose',{'Event':'event.southern_quickstart_scenario_intro','Index':0});ready()
    client.call('world.pause',{'Paused':True})
    versions=client.call('audit.initialize')
    assert versions=={'DCP':'0.3.2','DCD':'0.9.2','NE':'0.9.2','OldExchange':'0.4.1','Suppressed':False}
    assert client.script('return ::World.Events.fire("event.choose_ambition",false);') is False
    record('native_direct_event_isolation',{'blocked_unrequested_ambition':True})
    start=client.call('audit.observe');assert start['Ironman'] and len(start['Roster'])==3
    assert len({row['DCP'] for row in start['Roster']})==3 and len({row['DCD'] for row in start['Roster']})==3
    record('normal_four_mod_ironman_and_independent_identities',{'versions':versions,'roster':start['Roster']})
    provider=client.call('audit.provider');assert provider['Accepted'] and provider['Progress'] and not provider['Duplicate'] and not provider['Again']
    before=client.call('audit.observe');record('startup_honour_and_public_story_once',provider)
    native=client.call('campaign.autosave')['Name'];time.sleep(3)
    previous=client.status()['Epoch'];client.call('campaign.load_native',{'Name':native});wait(lambda s:s['Ready'] and s['Epoch']>previous)
    client.call('world.pause',{'Paused':True});loaded=client.call('audit.observe')
    assert loaded['MoneyType']=='float' and loaded['Money']==before['Money']
    assert loaded['Summary']['Counters']==before['Summary']['Counters'] and loaded['Stories']==before['Stories']
    assert client.call('audit.stale')=={'Provider':False,'Personal':False}
    record('actual_ironman_autosave_load_and_stale_handles',{'file':native+'.sav','before':before,'loaded':loaded})
    event('event.ne_stage1_stranger_by_the_road',['Rob','Close'])
    paid=client.call('audit.observe');assert paid['Money']==loaded['Money']+150 and paid['NECompleted'] and paid['NEStatus']=='completed'
    assert sum('trait.ne_stage1_ruthless' in row['Traits'] for row in paid['Roster'])==1
    assert paid['Summary']['Counters']['crowns']==loaded['Summary']['Counters']['crowns']
    record('native_ne_payout_excluded_from_contract_income',{'crowns_before':loaded['Money'],'crowns_after':paid['Money'],'roster':paid['Roster']})
    departed=client.call('audit.depart');assert departed['Accepted'] and departed['FallenBefore']==departed['FallenAfter']
    ready();gone=client.call('audit.observe');assert len(gone['Roster'])==2 and gone['Former']==paid['Former']+1
    record('native_personal_departure_and_company_reconciliation',{'departure':departed,'summary':gone['Summary']})
    client.call('audit.road');client.call('audit.wait_day',{'Day':10});wait(lambda s:s['Ready'] and s['Day']>=10 and s['Jobs']==s['Index'],180)
    event('event.oe_sealed_account',[0,0]);account=client.call('audit.observe')['Account'];assert account['Balance']==3 and account['Earned']==3 and account['IntroPaid']
    record('native_tallies_earned_without_wallet_assignment',account)
    client.call('audit.wait_day',{'Day':13});wait(lambda s:s['Ready'] and s['Day']>=13 and s['Jobs']==s['Index'],100)
    client.call('audit.road');event('event.oe_broker',[1]);account=client.call('audit.observe')['Account'];assert account['Visit']==1
    client.script('::World.State.DCP_openCompany();return true;')
    time.sleep(1)
    for tab in ('overview','chronicle','companies','honours'):
        client.call('ui.click',{'Selector':'.dcp-tab-'+tab});time.sleep(.7)
        geometry=client.call('ui.inspect',{'Selector':'.dcp-dialog [role=button], .dcp-dialog [role=tab]'})
        assert geometry and all(row['Box']['W']>0 and row['Box']['H']>0 for row in geometry if row['Visible'])
        record('native_dcp_tab_'+tab,geometry)
    write(session/'review-now.json',{'surface':'DCP Companies and Honours','seconds':20})
    time.sleep(20)
    client.call('ui.click',{'Selector':'.dcp-close'});ready()
    dispatch=client.call('audit.dispatch');assert dispatch['OK'],dispatch
    before_delivery=client.call('audit.observe');assert before_delivery['Account']['JobStatus']=='active'
    client.call('audit.deliver');time.sleep(3)
    during=client.script('return {Visible=::World.State.m.WorldTownScreen.isVisible(),Status=::OldExchangeRuntime.Store.capture().State.JobStatus,Balance=::OldExchangeRuntime.Store.capture().State.Balance};')
    assert during['Visible'] and during['Status']=='won' and during['Balance']==4
    client.script('::World.State.town_screen_main_dialog_module_onLeaveButtonClicked();return true;');ready();time.sleep(3)
    final=client.call('audit.observe');assert final['Account']['Earned']==4 and final['Account']['Balance']==4
    write(session/'expected-cold.json',final)
    record('native_dispatch_town_confirmation_and_engine_autosave',{'before':before_delivery,'during':during,'after':final,'file':native+'.sav'})
    # Deliberately use the engine-created Ironman filename for the next process.
    write(session/'cold-checkpoint.json',{'filename':native+'.sav'})
    return {'schema':1,'all_passed':True,'cases':cases,'fixtures':'Native placement, accelerated days, bread/mood and public provider records. No balance/pacing acceptance.'}
