"""Package the source checked by the current offline and browser runs."""
from pathlib import Path
from validate import source_hashes
import argparse,hashlib,json,re,zipfile
ROOT=Path(__file__).resolve().parents[1]
def digest(raw):return hashlib.sha256(raw).hexdigest()
def verified_reports(offline, browser, hashes, fixture_sha256, harness_sha256, offline_sources, browser_sources):
    reports = []
    for path in (offline, browser):
        report = json.loads(path.read_text(encoding='utf-8'))
        if report.get('status') != 'passed' or report.get('runtimeHashes') != hashes:
            raise ValueError(f'Validation must pass for the exact current runtime: {path}')
        if report.get('fixtureSHA256') != fixture_sha256:
            raise ValueError(f'Validation used a different production fixture: {path}')
        reports.append(report)
    if reports[0].get('sourceHashes') != offline_sources:
        raise ValueError('Offline validation sources changed')
    if (reports[1].get('harnessSHA256') != harness_sha256 or reports[1].get('errors')
            or reports[1].get('harnessSourceHashes') != browser_sources):
        raise ValueError('Browser harness changed or reported errors')
    if reports[1].get('completedModes') != ['standalone', 'dcd', 'dcd-ne']:
        raise ValueError('Packaging requires the full browser report. Supply both companion UI roots to tools/browser.py.')
    return reports


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--offline', type=Path, required=True)
    p.add_argument('--browser', type=Path, required=True)
    p.add_argument('--output',type=Path,help='Fresh directory inside artifacts/packages; retains earlier candidate packages')
    a=p.parse_args()
    files={str(f.relative_to(ROOT)).replace('\\','/'):f.read_bytes() for f in sorted((ROOT/'mod').rglob('*')) if f.is_file()}
    hashes={k:digest(v) for k,v in files.items()}
    fixture_sha256 = digest((ROOT / 'artifacts/fixture.json').read_bytes())
    harness_sha256 = digest((ROOT / 'tests/browser.cjs').read_bytes())
    browser_sources = {f.relative_to(ROOT).as_posix(): digest(f.read_bytes())
                       for f in (ROOT / 'tests').glob('*.cjs')}
    offline, browser = verified_reports(a.offline, a.browser, hashes, fixture_sha256,
                                        harness_sha256, source_hashes(), browser_sources)
    for name in files:
        if Path(name).suffix not in {'.nut','.js','.css','.png'} or not name.startswith(('mod/scripts/','mod/dynamic_company_profile/','mod/ui/','mod/gfx/')):raise ValueError('Unexpected runtime file: '+name)
    preload=files['mod/scripts/!mods_preload/mod_dynamic_company_profile.nut'].decode()
    version=re.search(r'Version="(\d+\.\d+\.\d+)"',preload).group(1)
    dest=(ROOT/'release') if a.output is None else a.output.resolve()
    if a.output is not None and (not dest.is_relative_to((ROOT/'artifacts/packages').resolve()) or dest.exists()):
        raise ValueError('Use a fresh output directory inside artifacts/packages')
    dest.mkdir(parents=True,exist_ok=True);target=dest/f'mod_dynamic_company_profile-{version}.zip'
    if target.exists():raise ValueError('Package already exists; use --output with a fresh directory')
    with zipfile.ZipFile(target,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9) as z:
        for name,raw in files.items():
            info=zipfile.ZipInfo(name.removeprefix('mod/'),date_time=(1980,1,1,0,0,0));info.create_system=0;info.external_attr=0x20;info.compress_type=zipfile.ZIP_DEFLATED;z.writestr(info,raw)
    with zipfile.ZipFile(target) as z:
        if z.testzip() is not None or len(z.namelist())!=len(files):raise ValueError('ZIP verification failed')
        for name,raw in files.items():
            if z.read(name.removeprefix('mod/'))!=raw:raise ValueError('Package source mismatch')
    summary={'version':version,'status':'offline_and_browser_validated','package':target.name,'sha256':digest(target.read_bytes()),'runtimeFiles':len(files),'runtimeHashes':hashes,
             'nativeGameplayAccepted':False,'fixtureSHA256':fixture_sha256,
             'browserHarnessSHA256':harness_sha256,
             'offlineChecks':offline['checks'],'browserCaseCount':len(browser['cases'])}
    evidence=dest/version;evidence.mkdir(exist_ok=True)
    (evidence/'validation-summary.json').write_bytes((json.dumps(summary,indent=2)+'\n').encode('utf-8'))
    print(json.dumps({k:summary[k] for k in ['version','status','package','sha256','runtimeFiles']},indent=2))
if __name__=='__main__':main()
