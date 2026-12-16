"""Offline validation only. Reads dependency/native references; writes in DCP."""
import argparse, hashlib, json, re, subprocess, sys
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]

from research import runtime_script_inputs

def source_hashes():
    paths = [ROOT / 'docs/pay-audit-0.3.json', ROOT / 'DEVELOPMENT.md']
    for folder in ('mod', 'tests', 'tools', 'assets-source', 'examples', 'modder'):
        paths.extend(f for f in sorted((ROOT / folder).rglob('*'))
                     if f.is_file() and '__pycache__' not in f.parts and f.suffix not in {'.pyc', '.pyo'}
                     and not (folder == 'modder' and f.suffix.lower() == '.zip'))
    return {f.relative_to(ROOT).as_posix(): hashlib.sha256(f.read_bytes()).hexdigest() for f in paths}

def command(args):
    p=subprocess.run([str(a) for a in args],cwd=ROOT,capture_output=True,text=True,encoding='utf-8',errors='replace',timeout=120)
    text=p.stdout+p.stderr
    if p.returncode or re.search(r'AN ERROR HAS|COMPILE ERROR|\bFAIL\b|error end of statement',text,re.I):
        raise RuntimeError(text[-7000:])
    return text

def native_methods(text):
    """Read function bodies without modifying native code; private fixture only."""
    text=text.replace('\r','')
    out={}
    for m in re.finditer(r'\bfunction\s+(\w+)\s*\(',text):
        start=text.find('{',m.end());level=0;quote=None;escape=False;line=False;block=False;i=start
        while i<len(text):
            ch=text[i];n=text[i:i+2]
            if line:
                if ch=='\n':line=False
            elif block:
                if n=='*/':block=False;i+=1
            elif quote:
                if escape:escape=False
                elif ch=='\\':escape=True
                elif ch==quote:quote=None
            elif n=='//':line=True;i+=1
            elif n=='/*':block=True;i+=1
            elif ch in '\"\'':quote=ch
            elif ch=='{':level+=1
            elif ch=='}':
                level-=1
                if level==0:out[m[1]]=text[m.start():i+1];break
            i+=1
    return out

def compile_scripts(sq, out):
    files=[file for folder in ('mod','tests','examples','modder') for file in (ROOT/folder).rglob('*.nut')]
    for i,f in enumerate(files):command([sq,'-c','-o',out/f'{i}.cnut',f])
    return len(files)

def honour_author_examples(out):
    documentation = (ROOT / 'modder/README.md').read_text(encoding='utf-8')
    _, heading, section = documentation.partition('## Add a built-in honour\n')
    rows = re.findall(r'```squirrel\n(.*?)\n```', section.split('\n## ', 1)[0], re.S)
    if not heading or len(rows) != 2:
        raise ValueError('Expected both company honour recipes in modder/README.md')
    source = (ROOT / 'mod/dynamic_company_profile/honours.nut').read_text(encoding='utf-8')
    start = 'local builtins = [\n'
    if source.count(start) != 1:
        raise ValueError('Cannot find the built-in company honour list')
    result = out / 'honour-author-examples.nut'
    result.write_text(source.replace(start, start + '\n'.join(rows) + '\n', 1), encoding='utf-8')
    return result

def production_acceptance(sq, msu, author_examples):
    hooks = runtime_script_inputs()
    method_names = set()
    for f in (ROOT/'mod/dynamic_company_profile').glob('*.nut'):
        text = f.read_text(encoding='utf-8')
        method_names.update(re.findall(r'q\.(\w+)\s*=', text))
    method_names.update(['fadeOutAndDie','isAbleToSee','onExecute','getMercenaries','getBanner','isInLoadingScreen','getTitle','getBuyPrice','getSellPrice','getBuyPriceMult','getSellPriceMult','makeMiniboss','getXPValue','isResurrected','onResurrected','checkMorale','push','pop','popAll','hasBacksteps','isAllowingCancel','setEnviroment','create','destroy'])
    sources={};chunks=['::NativeFunctions <- {};'];native={};inheritance={}
    for path in hooks:
        file=ROOT/'artifacts/reference/vanilla'/f'{path}.nut';raw=file.read_bytes()
        sources[path]=hashlib.sha256(raw).hexdigest()
        text=raw.decode();native[path]=native_methods(text)
        parent=re.search(r'\binherit\("([^"]+)"',text)
        if parent:inheritance[path]=parent[1]
        chunks.append('::NativeFunctions['+json.dumps(path)+'] <- {\n'+'\n'.join(v for k,v in native[path].items() if k in method_names)+'\n};')
    # Modern Hooks can wrap inherited methods. Resolve only from inspected
    # native inheritance and original ancestor bodies, never a fake no-op.
    inherited=[]
    for path in native:
        for name in sorted(method_names-native[path].keys()):
            parent=inheritance.get(path);seen={path}
            while parent in native and parent not in seen:
                seen.add(parent)
                if name in native[parent]:
                    chunks.append('::NativeFunctions['+json.dumps(path)+']['+json.dumps(name)+'] <- ::NativeFunctions['+json.dumps(parent)+']['+json.dumps(name)+'];')
                    inherited.append({'path':path,'method':name,'owner':parent});break
                parent=inheritance.get(parent)
    (ROOT/'artifacts/native-functions.nut').write_text('\n'.join(chunks),encoding='utf-8')
    output=command([sq,ROOT/'tests/run.nut',ROOT,msu,author_examples])
    if 'PASS offline checks=' not in output:raise ValueError('Missing offline acceptance marker: '+output)
    return output, sources, inherited

def registration_acceptance(sq):
    registration=command([sq,ROOT/'tests/registration1112.nut',ROOT])
    if 'PASS declared Hooks/MSU registration checks=2' not in registration:raise ValueError('Missing preload registration acceptance marker: '+registration)
    return registration

def native_loadout():
    native_paths=set(json.loads((ROOT/'artifacts/reference/native-paths.json').read_text(encoding='utf-8')))
    content='\n'.join(p.read_text(encoding='utf-8') for p in (ROOT/'mod/dynamic_company_profile').glob('*.nut'))
    item_paths=re.findall(r'"(scripts/(?:items|skills)/[^"]+)"',content)
    item_paths+=['scripts/items/'+p for p in re.findall(r'"((?:weapons|shields|armor|helmets|ammo)/[^"]+)"',content)]
    parents=[]
    for f in (ROOT/'mod/scripts/entity/tactical').rglob('*.nut'):
        parents+=re.findall(r'inherit\("([^"]+)"',f.read_text(encoding='utf-8'))
    for path in item_paths+parents:
        if path+'.cnut' not in native_paths:raise ValueError('Missing native content: '+path)
    return len(item_paths+parents)

def pay_gate(out):
    command([sys.executable,'-B',ROOT/'tools/audit_pay.py','--output',out/'pay-audit.json'])
    pay=json.loads((out/'pay-audit.json').read_text(encoding='utf-8'))
    if pay['decision']!='defer_rank_pay' or pay['productionPayHooks']!=0:raise ValueError('Unexpected pay gate')
    if pay!=json.loads((ROOT/'docs/pay-audit-0.3.json').read_text(encoding='utf-8')):raise ValueError('Documented pay audit differs from current native inputs')
    return pay

def legacy_dependencies():
    for f in (ROOT/'mod').rglob('*'):
        if f.suffix in ('.nut','.js') and re.search(r'::mods_|mod_hooks|mods_hook',f.read_text(encoding='utf-8')):raise ValueError('Forbidden legacy dependency/API')

def approved_frames():
    manifest=json.loads((ROOT/'assets-source/frames.json').read_text(encoding='utf-8'))
    for frame in manifest['frames']:
        raw=(ROOT/frame['path']).read_bytes()
        if hashlib.sha256(raw).hexdigest()!=frame['sha256']:raise ValueError('Frame hash changed')
        if raw[16:24] != b'\x00\x00\x008\x00\x00\x008' or raw[25]!=6:raise ValueError('Frame must be 56px RGBA')

def honour_export():
    command([sys.executable,'-B',ROOT/'tools/honour_assets.py'])

CHARTERS=('pale_sashes','iron_measure','cinder_hounds','red_account')
COPY_SOURCES=(
    'mod/dynamic_company_profile/living_defs.nut','mod/dynamic_company_profile/character.nut',
    'mod/dynamic_company_profile/rivals.nut','mod/dynamic_company_profile/passives.nut',
    'mod/ui/mods/dynamic_company_profile/company.js','mod/ui/mods/dynamic_company_profile/company.css',
    'mod/dynamic_company_profile/living.nut','mod/dynamic_company_profile/companies.nut',
    'mod/dynamic_company_profile/settings.nut','mod/dynamic_company_profile/ui.nut',
    'mod/scripts/ui/screens/world/company_profile_screen.nut','mod/dynamic_company_profile/captains.nut',
    'mod/dynamic_company_profile/captains_runtime.nut','mod/dynamic_company_profile/core.nut',
    'mod/dynamic_company_profile/benefits.nut','mod/dynamic_company_profile/character_runtime.nut')

def charter_copy():
    captains=(ROOT/'mod/dynamic_company_profile/captains.nut').read_text(encoding='utf-8')
    rivals=(ROOT/'mod/dynamic_company_profile/rivals.nut').read_text(encoding='utf-8')
    for key in CHARTERS:
        if key not in captains or key not in rivals:raise ValueError('Missing company charter: '+key)
    for relative in COPY_SOURCES:
        if not (ROOT/relative).is_file():raise ValueError('Missing company source: '+relative)
    return len(COPY_SOURCES)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--sq', type=Path, required=True, help='Path to the local Squirrel compiler')
    p.add_argument('--msu', type=Path, default=ROOT / 'artifacts/reference/msu', help='Extracted MSU root containing utils/serialization.nut')
    p.add_argument('--output', type=Path, required=True, help='Fresh directory under artifacts/')
    a=p.parse_args();out=a.output.resolve()
    if not out.is_relative_to(ROOT / 'artifacts') or out.exists():
        p.error('Use a fresh output directory under artifacts/')
    for label, path in [('Squirrel compiler', a.sq), ('MSU serializer', a.msu / 'utils/serialization.nut'),
                        ('Native reference manifest', ROOT / 'artifacts/reference/native-paths.json')]:
        if not path.is_file():
            p.error(f'{label} not found: {path}. Run tools/research.py to prepare game and MSU references.')
    a.sq, a.msu = a.sq.resolve(), a.msu.resolve()
    out.mkdir(parents=True)
    inputs=source_hashes()
    report={'status':'failed','nativeGameplayAccepted':False,'checks':[]}
    try:
        report['checks'].append({'name':'squirrel-compilation','files':compile_scripts(a.sq, out)})
        output, sources, inherited = production_acceptance(a.sq, a.msu, honour_author_examples(out))
        print(output.strip())
        report['checks'].append({'name':'production-core-native-wrappers-msu','output':output.strip()})
        registration=registration_acceptance(a.sq)
        report['checks'].append({'name':'declared-hooks-msu-registration','output':registration.strip()})
        report['checks'].append({'name':'installed-native-loadout-and-parent-paths','paths':native_loadout()})
        pay=pay_gate(out)
        report['checks'].append({'name':'native-pay-family-audit-and-isolated-prototype','families':pay['familiesCount'],'decision':pay['decision']})
        legacy_dependencies()
        approved_frames()
        report['checks'].append({'name':'exact-approved-frames','frames':5})
        honour_export()
        report['checks'].append({'name':'company-honour-master-frame-export','assets':9})
        report['checks'].append({'name':'company-charter-sources','charters':4,'sources':charter_copy()})
        report['nativeSourceHashes']=sources
        report['nativeInheritedMethods']=inherited
        report['runtimeHashes']={str(f.relative_to(ROOT)).replace('\\','/'):hashlib.sha256(f.read_bytes()).hexdigest() for f in (ROOT/'mod').rglob('*') if f.is_file()}
        if source_hashes()!=inputs:raise ValueError('Validation inputs changed during this run; preserve it and rerun on frozen source')
        report['sourceHashes']=inputs
        report['fixtureSHA256']=hashlib.sha256((ROOT/'artifacts/fixture.json').read_bytes()).hexdigest()
        report['status']='passed'
    except Exception as e:report['error']=str(e);raise
    finally:(out/'report.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')

if __name__=='__main__':main()
