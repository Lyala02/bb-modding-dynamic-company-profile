"""Real A -> B -> A boundaries; IDs may repeat, authority must not."""
import time
from bb_agent_bridge.files import read,write


def run(client,session):
    config=read(session/'session.json');company_b='AB Isolated Company B 01'
    assert company_b in config['companies']
    cases=[]
    def record(name,facts):
        cases.append({'case':name,'passed':True,'facts':facts});write(session/'scenario-progress.json',{'cases':cases})
    def wait(test,timeout=120):
        end=time.monotonic()+timeout
        while time.monotonic()<end:
            try:
                state=client.status()
                if state.get('SettingsVisible') and not state.get('SettingsAnimating'):client.call('settings.accept_defaults')
                if test(state):return state
            except (FileNotFoundError,TimeoutError):pass
            time.sleep(.3)
        raise TimeoutError('Company switch state did not settle')
    client.call('campaign.load',{'Suffix':'Pressure'});client.wait_ready(120);client.call('world.pause',{'Paused':True});client.call('audit.initialize')
    client.script('::AgentBridge.SuppressAutosaves=true;local a=::DCPBridgeAudit;a.StaleContext=a.Provider.getContext();a.StaleHandle=a.Personal.capture(::World.getPlayerRoster().getAll()[0]);::DCPBridgeBoundaries.OldOwner <- ::OldExchangeRuntime.Store.capture();::DCPBridgeBoundaries.OldScreen <- ::World.State.m.DCPScreen;::AgentBridge.register("audit.prepare_new_company",function(args){::AgentBridge.IsolateEvents=false;::AgentBridge.IsolateAI=false;return true;},"menu");return true;')
    a=client.call('audit.observe');raw_a=client.script('return ::OldExchangeRuntime.Store.capture().Raw;')
    assert len(a['Roster'])==9 and a['Stories']['Total']>0
    client.call('campaign.exit');wait(lambda s:s['Mode']=='menu')
    client.call('audit.prepare_new_company');client.call('campaign.start',{'Company':company_b,'Ironman':False,'Seed':'BRIDGEBETA'})
    wait(lambda s:s['EventID']=='event.southern_quickstart_scenario_intro' and s['EventVisible'] and not s['EventAnimating'])
    client.call('event.choose',{'Event':'event.southern_quickstart_scenario_intro','Index':0});client.wait_ready(100)
    client.call('world.pause',{'Paused':True});client.call('audit.initialize');b=client.call('audit.observe')
    assert b['Name']==company_b and len(b['Roster'])==3 and b['Account']['Balance']==0 and b['Account']['Visit']==0 and b['Stories']['Total']==0
    assert client.call('audit.stale')=={'Provider':False,'Personal':False}
    refused=client.script('local O=::OldExchangeRuntime,old=::DCPBridgeBoundaries.OldOwner,raw=O.Store.capture().Raw,rejected=false;try{O.Store.save(old,old.State);}catch(error){rejected=true;}local screen=::DCPBridgeBoundaries.OldScreen;local reply=screen.onCompanies({Epoch=screen.m.Epoch,OpenToken=screen.m.OpenToken,Page=0,Filter="active",Request=1});return {Rejected=rejected,Unchanged=O.Store.capture().Raw==raw,StaleUI=reply==null};')
    assert refused=={'Rejected':True,'Unchanged':True,'StaleUI':True}
    record('distinct_company_new_state_and_old_authorities_refused',{'a_roster':a['Roster'],'b_roster':b['Roster'],'guards':refused,'b_account':b['Account']})
    positive=client.script('local a=::DCPBridgeAudit,api=a.Provider,ctx=api.getContext(),p=::CompanyProfile.getSummary().Members[0];local entry={Instance="switch_b",Title="A Separate Road",Text="Synthetic second-company provider record.",Participants=[{UID=p.UID,Name=p.Name,DossierUID=p.DossierUID}]};local story=api.recordStory(ctx,entry),progress=api.setProgress(ctx,"witness",3),O=::OldExchangeRuntime,c=O.Store.capture();O.Store.save(c,c.State);return {Story=story,Progress=progress,Balance=O.Store.capture().State.Balance};')
    assert positive=={'Story':True,'Progress':True,'Balance':0}
    record('new_company_fresh_owner_positive_controls',positive)
    client.call('campaign.load',{'Suffix':'Pressure','Company':config['company']})
    wait(lambda s:s['Ready'] and s['Company']==config['company']);client.call('world.pause',{'Paused':True});client.call('audit.initialize')
    returned=client.call('audit.observe');raw_returned=client.script('return ::OldExchangeRuntime.Store.capture().Raw;')
    assert raw_returned==raw_a
    for key in ('Money','Roster','Former','Stories'):assert returned[key]==a[key],key
    for key in ('Counters','Members','Honours'):assert returned['Summary'][key]==a['Summary'][key],key
    record('actual_a_b_a_native_reload_without_cross_company_data',{'company':returned['Name'],'roster_count':len(returned['Roster']),'story_count':returned['Stories']['Total'],'account_bytes':len(raw_returned)})
    return {'schema':1,'all_passed':True,'cases':cases,'fixture':'Account A is the explicitly synthetic maximum-envelope checkpoint; this proves isolation, not earned currency or balance.'}
