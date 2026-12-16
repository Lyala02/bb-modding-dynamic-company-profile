"""Native checkpoint must remain byte-identical after rejected invalid owned data."""
import time
from pathlib import Path
from bb_agent_bridge.files import read,write,sha,copy_verified


def run(client,session):
    def wait(predicate,timeout=160):
        end=time.monotonic()+timeout
        while time.monotonic()<end:
            try:s=client.status()
            except (TimeoutError,FileNotFoundError):time.sleep(.3);continue
            if s.get('SettingsVisible') and not s.get('SettingsAnimating'):client.call('settings.accept_defaults')
            if predicate(s):return s
            time.sleep(.3)
        raise TimeoutError('Native state not ready')
    wait(lambda s:s['Mode']=='menu');client.call('campaign.start',{'Ironman':True,'Seed':'SAVESAFETY'})
    wait(lambda s:s['EventVisible'] and not s['EventAnimating'])
    client.call('event.choose',{'Event':'event.southern_quickstart_scenario_intro','Index':0});wait(lambda s:s['Ready'])
    client.call('world.pause',{'Paused':True});client.call('audit.initialize');cases=[]
    profile=Path(read(session/'session.json')['profile'])
    for kind in ('company','company_unready','company_loading','personal','personal_loading','memorial','former','msu_saving','msu_loading'):
        name=client.call('campaign.autosave')['Name'];time.sleep(3)
        file=profile/'savegames'/(name+'.sav');before=sha(file)
        copy_verified(file,session/('valid-before-'+kind+'.sav'))
        result=client.call('audit.invalid_save',{'Kind':kind,'Name':name});time.sleep(2)
        after=sha(file);result['OriginalFilePreserved']=after==before;result['BeforeSHA256']=before;result['AfterSHA256']=after
        copy_verified(file,session/('after-'+kind+'.sav'))
        passed=result['CaughtBeforeNativeReturn'] and result['OriginalFilePreserved'] and result['CompanyAvailable'] and result['MarkersAfterCall']==result['MarkersAtEntry'] and not result['ReconstructedDuringLoading']
        cases.append({'case':'native_invalid_'+kind+'_save_preserves_actual_ironman_file','passed':passed,'facts':result})
        write(session/'scenario-progress.json',{'cases':cases})
    before=client.call('audit.observe');name=client.call('campaign.autosave')['Name'];time.sleep(3)
    epoch=client.status()['Epoch']
    client.call('campaign.load_native',{'Name':name});client.wait_ready(160,after_epoch=epoch)
    loaded=client.call('audit.observe')
    keys=('Name','Money','Ironman','Roster','Account','Former')
    exact=all(before[k]==loaded[k] for k in keys) and before['Summary']['Counters']==loaded['Summary']['Counters']
    cases.append({'case':'valid_native_ironman_save_load_after_all_rejections','passed':exact,'facts':{'NativeSave':name,'Compared':list(keys)+['Summary.Counters']}})
    write(session/'expected-integrity-cold.json',{'Name':name,'Values':{k:loaded[k] for k in keys},'Counters':loaded['Summary']['Counters']})
    return {'schema':1,'all_passed':all(c['passed'] for c in cases),'cases':cases,'fixtures':'Intentional invalid owned fields, restored immediately. Before/after native files retained; corrupted files are never loaded.'}
