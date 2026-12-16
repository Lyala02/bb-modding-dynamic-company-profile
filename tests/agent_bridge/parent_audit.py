"""One warm native regression batch for the parent audit; paths supplied by bridge config."""
import time
from bb_agent_bridge.files import write


def run(client, session):
    cases = []
    def record(name, facts):
        cases.append({'case': name, 'passed': True, 'facts': facts})
        write(session / 'scenario-progress.json', {'cases': cases})
    def wait(predicate, timeout=240):
        end = time.monotonic() + timeout
        while time.monotonic() < end:
            try:
                state = client.status()
            except (TimeoutError, FileNotFoundError):
                time.sleep(.3)
                continue
            if state.get('SettingsVisible') and not state.get('SettingsAnimating'):
                client.call('settings.accept_defaults')
            if state.get('Stopped'):
                raise RuntimeError(client.call('jobs.status'))
            if predicate(state):
                return state
            time.sleep(.3)
        raise TimeoutError(str(client.status()))
    def snapshot():
        result = client.call('audit034.snapshot')
        assert result['DayType'] == result['ExchangeDayType'] == 'integer', result
        assert result['ExchangeReady'] and result['RosterDepth'] == result['EmployerDepth'] == 0
        return result
    def advance(day):
        queued = client.call('audit034.wait', {'Day': day})
        wait(lambda s: s['Ready'] and s['Day'] >= day and s['Jobs'] == s['Index'] == queued)
        return client.call('audit034.populate')
    def checkpoint(suffix):
        before = snapshot()
        client.call('campaign.save', {'Suffix': suffix})
        time.sleep(3)
        epoch = client.status()['Epoch']
        client.call('campaign.load', {'Suffix': suffix})
        wait(lambda s: s['Ready'] and s['Epoch'] > epoch)
        client.call('audit034.initialize')
        after = snapshot()
        assert before == after, {'before': before, 'after': after}
        return after
    wait(lambda s: s['Mode'] == 'menu')
    env = client.call('audit034.environment')
    assert env['DCP'] == '0.3.4' and env['Windowed'] and env['Master'] == 0, env
    record('version_and_muted_windowed_environment', env)
    client.call('campaign.start', {'Seed': 'DCP034AUDIT'})
    wait(lambda s: s['EventVisible'] and not s['EventAnimating'])
    client.call('event.choose', {'Event': 'event.southern_quickstart_scenario_intro', 'Index': 0})
    wait(lambda s: s['Ready'])
    client.call('audit034.initialize')
    initial = snapshot()
    record('native_calendar_type_at_campaign_start', initial)
    returned = client.call('audit034.return')
    assert returned['Second'] > returned['First']
    record('real_actor_observed_absence_and_return', returned)
    record('native_return_membership_binary_checkpoint', checkpoint('Returned'))
    record('native_dismissal_reentrant_refresh_and_save_refusal', client.call('audit034.dismiss'))
    record('native_dismissal_binary_checkpoint', checkpoint('Dismissed'))
    rank = client.call('audit034.rank_fixture')
    assert rank['Fixture'] and not rank['ActualCampaignCountersChanged']
    record('native_vm_synthetic_rank_gap_and_codec', rank)
    advance(initial['Day'] + 1)
    record('native_calendar_type_after_real_day_rollover', snapshot())
    advance(14)
    record('real_charter_employer_assignment_and_scheduler', client.call('audit034.employer'))
    record('day14_charter_orders_troops_and_tallies_binary_checkpoint', checkpoint('Charter'))
    client.call('dev.eval', {'Code': '::World.State.DCP_openCompany();return true;'})
    write(session / 'review-ready.json', {'surface': 'DCP 0.3.4 profile after return/dismissal/day14 native regression'})
    end = time.monotonic() + 240
    while not (session / 'review-ack.json').exists():
        if time.monotonic() > end:
            raise TimeoutError('Game-window screenshot review was not acknowledged')
        time.sleep(.3)
    client.call('dev.eval', {'Code': '::World.State.m.MenuStack.pop();return true;'})
    record('actual_profile_screen_after_native_regressions', {'direct_game_window_review': True})
    return {'schema': 1, 'all_passed': True, 'cases': cases,
            'fixtures': 'Temporary real actor transfer/return; reentrant skill observer during actual native dismissal; accelerated native calendar with food, money, mood and hidden player; faction delay forced for one actual update; rank scenario is synthetic and separate from the campaign ledger. No natural pacing or combat balance claim.'}
