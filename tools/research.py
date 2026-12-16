"""Extract private read-only inputs into this checkout. Never deploy or launch."""
from pathlib import Path
import argparse, json, re, subprocess, zipfile

ROOT = Path(__file__).resolve().parents[1]

def runtime_script_inputs():
    required = {'scripts/entity/world/world_entity', 'scripts/ai/world/orders/mercenary_order',
                'scripts/ai/world/world_controller', 'scripts/ai/world/orders/move_order',
                'scripts/ai/world/orders/wait_order', 'scripts/entity/tactical/humans/mercenary',
                'scripts/entity/tactical/humans/mercenary_ranged', 'scripts/entity/tactical/wardog',
                'scripts/entity/tactical/actor', 'scripts/entity/tactical/enemies/zombie',
                'scripts/ui/global/menu_stack', 'scripts/items/item', 'scripts/entity/world/settlement'}
    for path in (ROOT / 'mod/dynamic_company_profile').glob('*.nut'):
        required.update(re.findall(r'\.hook\("([^"]+)"', path.read_text(encoding='utf-8')))
    return sorted(required)


def extract_msu(game_data, out):
    matches = []
    for path in sorted(game_data.glob('*.zip')):
        with zipfile.ZipFile(path) as archive:
            if 'msu/utils/serialization.nut' in archive.namelist():
                matches.append(path)
    if len(matches) != 1:
        raise ValueError('Install exactly one MSU ZIP before extracting validation inputs')
    with zipfile.ZipFile(matches[0]) as archive:
        for name in archive.namelist():
            if not name.startswith('msu/') or not name.endswith('.nut'):
                continue
            target = (out / name).resolve()
            if not target.is_relative_to((out / 'msu').resolve()):
                raise ValueError('Unsafe MSU reference path')
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(archive.read(name))


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--game-data', type=Path, required=True)
    p.add_argument('--tools', type=Path, required=True)
    a = p.parse_args()
    out = ROOT/'artifacts/reference'
    scripts = {'scripts/contracts/contract', 'scripts/contracts/contract_manager',
               'scripts/ambitions/ambition_manager', 'scripts/states/world/asset_manager',
               'scripts/states/world_state', 'scripts/states/tactical_state',
               'scripts/entity/tactical/player', 'scripts/statistics/statistics_manager',
               'scripts/ui/screens/character/character_screen',
               'scripts/ui/screens/world/modules/topbar/world_screen_topbar_options_module',
               'scripts/ui/screens/world/world_obituary_screen', 'scripts/ui/global/menu_stack',
               'scripts/entity/world/entity_manager', 'scripts/entity/world/party',
               'scripts/entity/world/world_entity', 'scripts/ai/world/orders/mercenary_order',
               'scripts/ai/world/world_controller', 'scripts/ai/world/orders/move_order',
               'scripts/ai/world/orders/wait_order', 'scripts/entity/tactical/humans/mercenary',
               'scripts/entity/tactical/humans/mercenary_ranged', 'scripts/entity/tactical/wardog',
               'scripts/factions/faction', 'scripts/entity/tactical/actor',
               'scripts/items/item', 'scripts/entity/world/settlement'}
    scripts.update(runtime_script_inputs())
    native_paths=set()
    for archive in sorted(a.game_data.glob('data_*.dat')):
        with zipfile.ZipFile(archive) as z:
            for name in z.namelist():
                native_paths.add(name)
                if '..' in Path(name).parts or Path(name).is_absolute():
                    raise ValueError('Unsafe reference path')
                if not (name.startswith('ui/') or name.startswith('gfx/ui/') or name.startswith('gfx/fonts/') or
                        name.removesuffix('.cnut') in scripts or
                        name.startswith('scripts/contracts/contracts/') and name.endswith('.cnut')):
                    continue
                dest = out/'vanilla'/name
                if name.endswith('/'): continue
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(z.read(name))
                if name.endswith('.cnut'):
                    subprocess.run([a.tools/'bbsq.exe','-d',dest],check=True,capture_output=True)
                    result = subprocess.run([a.tools/'nutcracker.exe',dest],check=True,capture_output=True)
                    source = result.stdout.decode('utf-8')
                    if not source.strip() or source.startswith('Error'): raise ValueError(name)
                    dest.with_suffix('.nut').write_text(source,encoding='utf-8')
    extract_msu(a.game_data, out)
    (out/'native-paths.json').write_text(json.dumps(sorted(native_paths)),encoding='utf-8')
    print('Private reference extraction complete:',out)

if __name__ == '__main__': main()
