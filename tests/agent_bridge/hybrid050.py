"""Batched native hybrid-company checks; requires an explicitly owned session."""
import time
from bb_agent_bridge.files import read, write


def run(client, session):
    cases = []
    settings_accepted = False

    def record(name, facts):
        cases.append({'case': name, 'passed': True, 'facts': facts})
        write(session / 'hybrid-progress.json', {'cases': cases})

    def wait(predicate, timeout=240):
        nonlocal settings_accepted
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            try:
                status = client.status()
            except (FileNotFoundError, TimeoutError):
                time.sleep(.25)
                continue
            if not settings_accepted and status.get('SettingsVisible') and not status.get('SettingsAnimating'):
                client.call('settings.accept_defaults')
                settings_accepted = True
            if status.get('Stopped'):
                raise RuntimeError(client.call('jobs.status'))
            if predicate(status):
                return status
            time.sleep(.25)
        raise TimeoutError(str(client.status()))

    def review(label, facts):
        write(session / ('review-' + label + '.json'), facts)
        print('REVIEW', label, flush=True)
        ack = session / ('review-' + label + '-ack.json')
        deadline = time.monotonic() + 1200
        while not ack.exists():
            if time.monotonic() > deadline:
                raise TimeoutError('Owned game-window placement/review missing: ' + label)
            time.sleep(.25)
        assert read(ack)['verified'] is True

    def snapshot():
        result = client.call('hybrid050.snapshot')
        assert result['Version'] == '0.5.1' and result['Schema'] == 4
        rows = result['Ventures']['Companies']
        assert result['Ventures']['Initialized'] and len(rows) == 6
        assert len({r['UID'] for r in rows.values()}) == len({r['Name'] for r in rows.values()}) == 6
        assert len({r['NativeID'] for r in result['Physical']}) <= 2
        assert all(not r['NativeMercenary'] for r in result['Physical'])
        return result

    def stable(result):
        return {k: result[k] for k in ('Ventures', 'CompanyData', 'LedgerDigest', 'Physical', 'Native', 'Charters')}

    def reload(suffix):
        before = snapshot()
        client.call('campaign.save', {'Suffix': suffix})
        time.sleep(2)
        epoch = client.status()['Epoch']
        client.call('campaign.load', {'Suffix': suffix})
        client.wait_ready(timeout=180, after_epoch=epoch)
        client.call('hybrid050.initialize')
        client.call('preview050.arm', {'ConfirmDisposable': True})
        after = snapshot()
        assert stable(before) == stable(after), {'before': before, 'after': after}
        record('actual_binary_reload_' + suffix, {'LedgerDigest': after['LedgerDigest'], 'Physical': after['Physical']})
        return after

    def advance(day):
        current = client.status()['Day']
        if current >= day:
            return snapshot()
        queued = client.call('hybrid050.advance', {'Day': day})
        assert queued['IsolateAI'] is False and queued['AcceleratedCalendar'] == 25
        wait(lambda s: s['Ready'] and s['Day'] >= day and s['Index'] == s['Jobs'] == queued['Queued'], timeout=480)
        return client.call('hybrid050.populate')

    wait(lambda s: s['Mode'] == 'menu')
    environment = client.call('hybrid050.environment')
    assert environment['DCP'] == '0.5.1' and environment['Windowed'] and environment['Master'] == 0
    review('00-menu', environment)
    record('muted_windowed_exact_composition', environment)
    assert client.call('hybrid050.defaults')['AdditionalRivals'] is True
    client.call('campaign.start', {'Seed': 'DCP050HYBRID'})
    intro = wait(lambda s: s['Ready'] or s['EventVisible'] and not s['EventAnimating'])
    if intro['EventVisible']:
        assert intro['EventID'] == 'event.southern_quickstart_scenario_intro', intro
        client.call('event.choose', {'Event': intro['EventID'], 'Index': 0})
    client.wait_ready(timeout=240)
    client.call('hybrid050.initialize')
    client.call('preview050.arm', {'ConfirmDisposable': True})
    initial = snapshot()
    identities = {key: (r['UID'], r['Name'], r['Doctrine']) for key, r in initial['Ventures']['Companies'].items()}
    record('six_seeded_companies_in_actual_campaign', {'Identities': identities, 'ProviderSlots': initial['ProviderSlots']})
    unicode = client.call('preview050.company_unicode')
    assert unicode['Accepted'] and unicode['Progress']
    observed_name = unicode['RecordedName']
    assert observed_name == 'Jürgen Łukasz 李' or observed_name.startswith('Jürgen Łukasz 李 ')
    assert unicode['Row']['Participants'] == [{'UID': unicode['ObservedUID'], 'Name': observed_name, 'DossierUID': None}]
    assert unicode['NativeNameRestored'] and unicode['NativeTitleRetained']
    record('actual_unicode_observation_and_public_company_story', unicode)
    refusals = client.call('preview050.company_refusals')
    assert refusals['Unchanged'] and refusals['Duplicate'] is False
    assert all(r['Refused'] and r['Unchanged'] for r in refusals['Cases'])
    record('native_vm_atomic_provider_refusals', refusals)
    reload('Early')
    first = advance(8)
    assert first['Physical'], first
    record('ordinary_native_manager_materializes_saved_identities', first)
    physical = reload('Physical')
    # Native AI stays enabled: actual movement/orders/service run on the real map.
    for target in (14, 21, 28, 35, 42, 50):
        result = advance(target)
        assert {key: (r['UID'], r['Name'], r['Doctrine']) for key, r in result['Ventures']['Companies'].items()} == identities
        assert len({r['NativeID'] for r in result['Physical']}) <= 2
        write(session / ('observed-day-' + str(target) + '.json'), result)
    result = snapshot()
    assert any(row['Outcome'] == 'verified_paid' for row in result['Transitions']), result['Transitions']
    assert any(row['State'] == 'offscreen' and row['Sequence'] > 1 for row in result['Transitions']), result['Transitions']
    record('actual_arrival_service_pay_and_safe_return_observed', {'Transitions': result['Transitions'], 'Physical': result['Physical']})
    record('authored_charters_retained_and_vanilla_population_separate', {'Charters': result['Charters'], 'Native': result['Native']})
    progress = client.call('preview050.company_advance')
    assert progress['Accepted'] and progress['FirstEarnedBefore'] == progress['FirstEarnedAfter']
    record('native_first_earned_date_retained_after_calendar_progress', progress)
    before = snapshot()
    for _ in range(8):
        assert snapshot()['LedgerDigest'] == before['LedgerDigest']
    record('repeated_public_diagnostic_reads_are_inert', {'Reads': 8, 'LedgerDigest': before['LedgerDigest']})
    client.script('::World.State.DCP_openCompany();return true;')
    time.sleep(1)
    client.call('ui.click', {'Selector': '.dcp-tab-companies'})
    time.sleep(1)
    review('01-companies', {'Surface': 'Actual native Company Profile Companies tab', 'Version': '0.5.1'})
    client.script('::World.State.m.MenuStack.pop();return true;')
    client.wait_ready(timeout=30)
    final = reload('Final')
    write(session / 'hybrid-final.json', final)
    record('final_same_build_native_checkpoint', {'LedgerDigest': final['LedgerDigest'], 'Physical': final['Physical']})
    return {'schema': 1, 'all_passed': True, 'cases': cases,
            'fixtures': '25x native calendar, supplied player food/money/mood and hidden player; ambient events isolated, native AI enabled. No rival treasury/troop/job outputs are supplied. Binary checkpoints and real native orders, not natural pacing evidence.',
            'pending': ['Independent cold continuation.', 'Controlled tactical gear/casualty and hostile/pursuit transition checks.', 'Tallies 0.6 backlog, three natural visits and actual DLC variants.', 'Human writing and long-term balance.']}
