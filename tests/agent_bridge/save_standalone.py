"""Actual standalone file integrity and MSU-marker checks, without DCD."""
import time
from pathlib import Path
from bb_agent_bridge.files import read,write,sha,copy_verified


def run(client,session):
    def wait(predicate,timeout=180):
        end=time.monotonic()+timeout
        while time.monotonic()<end:
            try:s=client.status()
            except (FileNotFoundError,TimeoutError):time.sleep(.3);continue
            if s.get('SettingsVisible') and not s.get('SettingsAnimating'):client.call('settings.accept_defaults')
            if predicate(s):return s
            time.sleep(.3)
        raise TimeoutError(str(client.status()))
    wait(lambda s:s['Mode']=='menu');client.call('campaign.start',{'Ironman':True,'Seed':'STANDALONESAVE'})
    wait(lambda s:s['EventVisible'] and not s['EventAnimating'])
    client.call('event.choose',{'Event':'event.southern_quickstart_scenario_intro','Index':0});wait(lambda s:s['Ready'])
    client.call('world.pause',{'Paused':True});versions=client.call('audit.initialize')
    assert versions['DCD'] is None and versions['NE'] is None and versions['OldExchange'] is None
    profile=Path(read(session/'session.json')['profile']);cases=[]
    for kind in ('counter','unready','loading','msu_saving','msu_loading'):
        name=client.call('campaign.autosave')['Name'];time.sleep(3)
        file=profile/'savegames'/(name+'.sav');before=sha(file);copy_verified(file,session/('before-'+kind+'.sav'))
        result=client.call('audit.standalone_invalid_save',{'Kind':kind,'Name':name});time.sleep(2)
        after=sha(file);copy_verified(file,session/('after-'+kind+'.sav'))
        result.update({'FilePreserved':before==after,'BeforeSHA256':before,'AfterSHA256':after})
        cases.append({'case':'standalone_invalid_'+kind+'_preserves_native_file_and_msu_markers',
                      'passed':result['Caught'] and result['Available'] and result['FilePreserved'] and result['After']==result['Entry'],'facts':result})
        write(session/'scenario-progress.json',{'cases':cases})
    name=client.call('campaign.autosave')['Name'];time.sleep(3);before=client.call('audit.observe');epoch=client.status()['Epoch']
    client.call('campaign.load_native',{'Name':name});wait(lambda s:s['Ready'] and s['Epoch']>epoch)
    after=client.call('audit.observe');exact=all(before[k]==after[k] for k in ('Name','Money','Roster')) and before['Summary']['Counters']==after['Summary']['Counters']
    cases.append({'case':'standalone_valid_ironman_save_load_after_rejected_saves','passed':exact,'facts':{'Name':name}})
    write(session/'standalone-save-final.json',{'Name':name,'Roster':after['Roster'],'Counters':after['Summary']['Counters'],'Money':after['Money']})
    return {'schema':1,'all_passed':all(c['passed'] for c in cases),'cases':cases,'fixtures':'Deliberately invalid counter/availability restored immediately. Real before/after native Ironman files retained, damaged files never loaded. No DCD, NE or Exchange installed.'}
