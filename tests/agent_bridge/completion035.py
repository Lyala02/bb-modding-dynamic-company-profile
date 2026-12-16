"""Finish the focused 0.3.5 native audit in one warm process, with actual screenshots."""
import time
from bb_agent_bridge.files import read, write


def run(client, session):
    cases = []
    def record(name, facts):
        cases.append({'case': name, 'passed': True, 'facts': facts})
        write(session / 'completion-progress.json', {'cases': cases})
    def wait(predicate, timeout=240):
        end = time.monotonic() + timeout
        while time.monotonic() < end:
            try:
                s = client.status()
            except (FileNotFoundError, TimeoutError):
                time.sleep(.3)
                continue
            if s.get('SettingsVisible') and not s.get('SettingsAnimating'):
                client.call('settings.accept_defaults')
            if s.get('Stopped'):
                raise RuntimeError(client.call('jobs.status'))
            if predicate(s):
                return s
            time.sleep(.3)
        raise TimeoutError(str(client.status()))
    def review(label, facts):
        write(session / ('review-' + label + '.json'), facts)
        print('REVIEW', label, flush=True)
        ack = session / ('review-' + label + '-ack.json')
        end = time.monotonic() + 1200
        while not ack.exists():
            if time.monotonic() > end:
                raise TimeoutError('Actual game-window review missing: ' + label)
            time.sleep(.3)
        result = read(ack)
        assert result['verified'], result
        record('game_window_review_' + label, result)
    def snapshot():
        r = client.call('complete.snapshot')
        assert r['Base']['DayType'] == r['Base']['ExchangeDayType'] == 'integer'
        assert r['Base']['ExchangeReady'] and r['Base']['RosterDepth'] == r['Base']['EmployerDepth'] == 0
        return r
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
        record('native_binary_reload_' + suffix.lower(), after)
        return after
    def advance(day):
        q = client.call('audit034.wait', {'Day': day})
        wait(lambda s: s['Ready'] and s['Day'] >= day and s['Jobs'] == s['Index'] == q)
        client.call('audit034.populate')
        return snapshot()
    def js(code):
        return client.call('dev.js', {'Code': code})
    def ui_wait(code):
        end = time.monotonic() + 30
        while time.monotonic() < end:
            if js(code):
                return
            time.sleep(.3)
        raise TimeoutError('Native frontend did not settle')
    wait(lambda s: s['Mode'] == 'menu')
    env = client.call('audit034.environment')
    assert env['DCP'] == '0.3.5' and env['Windowed'] and env['Master'] == 0
    record('frozen_version_and_muted_windowed_environment', env)
    review('00-menu', env)
    client.call('campaign.start', {'Seed': 'DCP034COMPLETE'})
    wait(lambda s: s['EventVisible'] and not s['EventAnimating'])
    client.call('event.choose', {'Event': 'event.southern_quickstart_scenario_intro', 'Index': 0})
    wait(lambda s: s['Ready'])
    client.call('audit034.initialize')
    record('returning_membership', client.call('audit034.return'))
    record('actual_reentrant_dismissal', client.call('audit034.dismiss'))
    checkpoint('Membership')
    record('native_exception_scope_unwinds', client.call('complete.unwind'))
    started = client.call('complete.death_start')
    wait(lambda s: s['Mode'] == 'tactical')
    wait(lambda s: client.call('complete.death_phase') == 1)
    review('01-native-battle', started)
    client.call('complete.death_finish')
    wait(lambda s: s['Mode'] == 'world' and s['Ready'])
    death = client.call('complete.death_result')
    assert death['Reentrant'] and death['NativeFallenAfter'] == death['NativeFallenBefore'] + 1
    record('actual_tactical_death_native_fallen_reason_and_reentrant_refresh', death)
    checkpoint('Fallen')
    record('controlled_native_rank_inputs', client.call('complete.rank_setup'))
    state = snapshot()
    for day in range(state['Base']['Day'] + 1, state['Base']['Day'] + 16):
        if state['Base']['RankBenefits']['Top']['Since'] is not None:
            break
        state = advance(day)
    start = state['Base']['RankBenefits']['Top']['Since']
    assert start is not None and state['Base']['RankBenefits']['Lead']['Since'] == start, state
    record('native_normal_report_starts_rank_hold', state)
    client.call('complete.outage', {'Day': start + 3})
    trace = []
    for day in range(state['Base']['Day'] + 1, start + 15):
        if day == start + 5:
            client.call('complete.renown', {'Value': 2000})
        if day == start + 6:
            client.call('complete.renown', {'Value': 7500})
        state = advance(day)
        rank = state['Base']['RankBenefits']
        trace.append({'Day': day, 'Renown': state['Renown'], 'Rank': rank, 'Honours': state['Honours']})
        assert rank['Top']['Since'] == rank['Lead']['Since'] == start, state
        if day in (start + 3, start + 4, start + 5):
            assert rank['Top']['Days'] == rank['Lead']['Days'] == 2, state
        if day == start + 4:
            assert state['SkippedCalls'] > 0
            record('real_calendar_observation_outage_pauses_without_reset_or_credit', checkpoint('PausedRank'))
        if day == start + 5:
            record('live_native_renown_dip_pauses_without_reset', state)
        if day == start + 7:
            assert rank['Top']['Confirmed'] is None and rank['Top']['Days'] == 4
            record('normal_report_refuses_incomplete_observed_hold', state)
        if day == start + 10:
            assert rank['Top']['Days'] == 7 and state['Benefits']['TopDays'] == 6 and rank['Top']['Confirmed'] is None
            record('seven_observed_days_wait_for_normal_confirmation', checkpoint('WaitingRank'))
    assert state['Base']['RankBenefits']['Top']['Confirmed'] == start + 14
    assert state['Base']['RankBenefits']['Lead']['Confirmed'] == start + 14
    assert state['Honours']['dcp_top_three']['Day'] == state['Honours']['dcp_unique_lead']['Day'] == start + 14
    write(session / 'native-rank-trace.json', trace)
    record('actual_daily_callbacks_and_regular_report_award_rank_honours', state)
    readonly = client.call('complete.readonly')
    assert readonly['Before'] == readonly['After']
    record('sixty_public_reads_do_not_advance_rank', readonly)
    record('native_charter_flag_employer_guard_and_scheduler', client.call('audit034.employer'))
    checkpoint('ConfirmedRank')
    client.call('dev.eval', {'Code': '::World.State.DCP_openCompany();return true;'})
    for tab in ('overview', 'chronicle', 'companies', 'honours'):
        client.call('ui.click', {'Selector': '.dcp-tab-' + tab})
        ui_wait('return $(".dcp-dialog img:visible").toArray().every(function(i){return i.complete&&i.naturalWidth>0;});')
        facts = js('var p=$(".dcp-dialog")[0],r=p.getBoundingClientRect();return {left:r.left,right:r.right,top:r.top,bottom:r.bottom,width:window.innerWidth,height:window.innerHeight,clipped:p.scrollWidth>p.clientWidth+1,text:$(".dcp-body").text().slice(0,2048)};')
        assert not facts['clipped'] and facts['left'] >= 0 and facts['right'] <= facts['width'] and facts['top'] >= 0 and facts['bottom'] <= facts['height']
        review('02-dcp-' + tab, facts)
    client.call('ui.click', {'Selector': '.dcp-close'})
    wait(lambda s: s['Ready'])
    exchange = client.call('complete.exchange_display')
    assert exchange['Opened']
    for tab in ('goods', 'account'):
        client.call('ui.click', {'Selector': '#oe-' + tab + '-tab'})
        ui_wait('return Screens.OldExchangeScreen.mContainer.find("img:visible").toArray().every(function(i){return i.complete&&i.naturalWidth>0;});')
        facts = js('var p=Screens.OldExchangeScreen.mPanel[0],r=p.getBoundingClientRect();return {left:r.left,right:r.right,width:window.innerWidth,clipped:p.scrollWidth>p.clientWidth+1,background:getComputedStyle(p).backgroundImage,text:$("#oe-'+tab+'").text().slice(0,2048)};')
        assert not facts['clipped'] and facts['left'] >= 0 and facts['right'] <= facts['width']
        review('03-exchange-' + tab, facts)
    client.call('ui.click', {'Selector': '.oe-close'})
    wait(lambda s: s['Ready'])
    final = checkpoint('Complete')
    write(session / 'completion-final.json', final)
    return {'schema': 1, 'all_passed': True, 'cases': cases,
            'fixtures': 'Native actor transfer, dismissal and forced tactical fatality; reentrant obituary observer; supplied native renown and four real provider parties; one-day observation outage; actual accelerated game clock with upkeep; real daily observers/reports and binary saves. Exchange appointment is a visual fixture. No natural balance/pacing or general migration claim.'}
