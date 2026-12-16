"""Grouped native storage, Mirror traits and cross-company boundary tests."""
import time
from bb_agent_bridge.files import write


def run(client,session):
    cases=[]
    def record(name,facts):
        cases.append({'case':name,'passed':True,'facts':facts});write(session/'scenario-progress.json',{'cases':cases})
    def wait(test,timeout=120):
        end=time.monotonic()+timeout
        while time.monotonic()<end:
            try:
                state=client.status()
                if state.get('SettingsVisible') and not state.get('SettingsAnimating'):client.call('settings.accept_defaults')
                if state.get('Stopped'):raise RuntimeError(client.call('jobs.status'))
                if test(state):return state
            except (FileNotFoundError,TimeoutError):pass
            time.sleep(.3)
        raise TimeoutError('Boundary state: '+str(client.status()))
    def ready():return wait(lambda s:s['Ready'])
    def choose(ident,choice):
        wait(lambda s:s['EventID']==ident and s['EventVisible'] and not s['EventAnimating'])
        index=client.call('audit.choice_index',{'ID':choice})
        client.call('event.choose',{'Event':ident,'Index':index});time.sleep(1)
    client.call('campaign.start',{'Ironman':False,'Seed':'BRIDGEBOUND'})
    wait(lambda s:s['EventID']=='event.southern_quickstart_scenario_intro' and s['EventVisible'] and not s['EventAnimating'])
    client.call('event.choose',{'Event':'event.southern_quickstart_scenario_intro','Index':0});ready();client.call('world.pause',{'Paused':True})
    client.call('audit.initialize');client.script('::AgentBridge.SuppressAutosaves=true;return true;')
    pressure=client.call('audit.pressure',timeout=180);assert pressure['RowsAdded']==1024 and pressure['Participants']<=1024
    record('native_provider_history_participant_pressure_and_historical_rename',pressure)
    before=client.call('audit.observe');client.call('campaign.save',{'Suffix':'ProviderPressure'});time.sleep(3)
    epoch=client.status()['Epoch'];client.call('campaign.load',{'Suffix':'ProviderPressure'});wait(lambda s:s['Ready'] and s['Epoch']>epoch)
    loaded=client.call('audit.observe');assert loaded['Summary']['Counters']==before['Summary']['Counters'] and loaded['Stories']==before['Stories']
    assert client.call('audit.pressure_replay')['Accepted'] is False
    record('native_provider_pressure_serialization',{'story_count':loaded['Stories']['Total'],'counters':loaded['Summary']['Counters']})
    client.call('audit.mirror_prepare');client.call('audit.wait_day',{'Day':100})
    wait(lambda s:s['Ready'] and s['Day']>=100 and s['Index']==s['Jobs'],240)
    client.call('audit.mirror_arm');entry=client.call('audit.mirror_enter');assert len(entry['Sources'])==8
    choose('event.ne_third_witness_enter','Prepare');choose('event.ne_third_witness_enter','Fight')
    wait(lambda s:s['Mode']=='tactical' and s['Owned'])
    deadline=time.monotonic()+90
    while time.monotonic()<deadline:
        observed=client.call('audit.mirror_status')
        if observed['Phase']==1:break
        time.sleep(.5)
    else:raise TimeoutError('Native reflection observation did not arrive')
    assert observed['Observed']['Reflections']==16
    record('native_determined_gifted_reflections_and_company_identity',{'entry':entry,'observation':observed})
    geometry=client.call('ui.inspect',{'Selector':'body'});assert geometry and geometry[0]['Visible']
    record('actual_tactical_frontend_bridge',geometry)
    write(session/'review-now.json',{'surface':'Native Mirror with sixteen reflections','seconds':25});time.sleep(25)
    client.call('audit.mirror_finish')
    wait(lambda s:s['Mode']=='world' and s['EventID']=='event.ne_third_witness_enter' and s['EventVisible'] and not s['EventAnimating'],120)
    counters=client.script('return ::CompanyProfile.getSummary().Counters;')
    assert counters['battles']==entry['Before']['battles']+1 and counters['victories']==entry['Before']['victories']+1 and counters['hires']==entry['Before']['hires']
    record('native_mirror_company_battle_once_without_reflection_hires',counters)
    choose('event.ne_third_witness_enter','Hire');choose('event.ne_third_witness_enter','Close');ready()
    after=client.call('audit.observe');assert len(after['Roster'])==9 and after['Summary']['Counters']['hires']==counters['hires']+1
    record('native_mirror_actual_reward_recipient',{'roster':after['Roster'],'counters':after['Summary']['Counters']})
    client.call('campaign.save',{'Suffix':'BeforeStorage'});time.sleep(3)
    account=client.call('audit.account_pressure');assert account['Bytes']<account['Maximum'] and account['Receipts']==8 and account['Reports']==4
    record('native_maximum_owned_account_envelope_fixture',account)
    client.call('campaign.save',{'Suffix':'Pressure'});time.sleep(3)
    epoch=client.status()['Epoch'];client.call('campaign.load',{'Suffix':'Pressure'});wait(lambda s:s['Ready'] and s['Epoch']>epoch)
    current=client.script('return ::OldExchangeRuntime.Store.capture().Raw;');assert current==account['Raw']
    record('native_maximum_account_envelope_load',{'bytes':len(current),'same_owned_string':True})
    epoch=client.status()['Epoch'];client.call('campaign.load',{'Suffix':'BeforeStorage'});wait(lambda s:s['Ready'] and s['Epoch']>epoch)
    rolled=client.call('audit.observe');assert rolled['Account']==after['Account']
    record('native_storage_fixture_rollback_restores_actual_account',rolled['Account'])
    write(session/'expected-cold.json',rolled)
    return {'schema':1,'all_passed':True,'cases':cases,'fixtures':'Synthetic public-provider/storage pressure, five native hires, two traits, accelerated calendar/upkeep, native placement and forced enemy deaths. No balance or organic-frequency claim.'}
