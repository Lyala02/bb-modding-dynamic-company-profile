"""One native process: save refusal boundaries, then transaction compatibility."""
import importlib.util
import time
from pathlib import Path
from bb_agent_bridge.files import write
from bb_agent_bridge.suite import require_passed


def run(client,session):
    # The pipeline copies this file into its evidence folder; find the authored
    # sibling suites through the retained source record, without machine paths.
    from bb_agent_bridge.files import read
    from bb_agent_bridge.files import copy_verified,sha
    source=Path(read(session/'scenario-source.json')['original']).parent
    frozen=session/'scenario-components';frozen.mkdir()
    components={}
    for name in ('save_integrity','transactions'):
        target=frozen/(name+'.py');copy_verified(source/target.name,target)
        components[target.name]=sha(target)
    write(session/'scenario-components.json',components)
    cases=[]
    for index,name in enumerate(('save_integrity','transactions')):
        if index:
            client.script('::AgentBridge.IsolateEvents=false;::AgentBridge.IsolateAI=false;return true;')
            client.call('campaign.exit')
            end=time.monotonic()+120
            while client.status()['Mode']!='menu':
                if time.monotonic()>end:raise TimeoutError('Previous owned campaign did not exit')
                time.sleep(.3)
        spec=importlib.util.spec_from_file_location('final_'+name,frozen/(name+'.py'))
        module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
        report=require_passed(module.run(client,session))
        write(session/(name+'-stage.json'),report)
        cases.extend(report['cases'])
    return {'schema':1,'all_passed':True,'cases':cases,
            'fixtures':'Two explicitly isolated synthetic native scenarios in one process. Each complete stage receipt is retained. Native files and independent observations remain separate from organic economy or pacing.'}
