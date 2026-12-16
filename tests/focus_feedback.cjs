'use strict';
const path = require('path');

exports.run = async function ({page, assert, capture, out, mode, report}) {
    const feedback = locator => locator.evaluate(node => {
        const style = getComputedStyle(node);
        const label = node.querySelector('.label');
        return {focused: document.activeElement === node, outline: style.outlineStyle,
                fill: style.backgroundColor, plate: style.backgroundImage,
                ring: getComputedStyle(node, '::after').borderTopStyle,
                underline: label ? getComputedStyle(label).textDecorationLine : null};
    });
    let checks = 0;
    const check = (condition, message) => { assert(condition, message); checks++; };

    await page.evaluate(() => {
        const screen = Screens.CompanyProfileScreen;
        screen.mTab = 'overview';
        screen.show({Summary: fixture.Summary, OpenToken: 72});
    });
    const brothers = page.locator('.dcp-stats .dcp-stat[aria-label="Brothers"]');
    const medal = page.locator('.dcp-honour').first();
    for (const control of [brothers, medal]) {
        const resting = await feedback(control);
        await control.click();
        await page.mouse.move(0, 0);
        const pointer = await feedback(control);
        check(pointer.focused && pointer.outline === 'none' && pointer.fill === resting.fill,
            'Pointer focus must leave the overview card free of any focus rectangle or fill');
    }
    await page.keyboard.press('Shift+Tab');
    await page.keyboard.press('Tab');
    const focusedMedal = await feedback(medal);
    check(focusedMedal.focused && focusedMedal.outline === 'none' && focusedMedal.fill === 'rgba(229, 196, 135, 0.19)',
        'The medal retains visible keyboard focus inside its surface');
    const name = await medal.getAttribute('aria-label');
    await page.waitForFunction(value => tooltipResult && tooltipResult[0].text === value, name);
    checks++;

    for (const [width, height, font] of [[1024, 768, 10], [1280, 800, 11], [1920, 1080, 13]]) {
        await page.setViewportSize({width, height});
        await page.evaluate(size => { document.documentElement.style.fontSize = size+'px'; }, font);
        for (const [tab, first, second] of [['companies','destroyed','disbanded'], ['chronicle','battles','contracts']]) {
            await page.evaluate(tab => {
                const s = Screens.CompanyProfileScreen;
                s.mTab = tab; s.mKind = 'all'; s.mCompanyFilter = 'active';
                s.show({Summary: fixture.Summary, OpenToken:72});
            }, tab);
            await page.mouse.move(0, 0);
            const a = page.locator('.dcp-record-filter[data-filter="'+first+'"]');
            const b = page.locator('.dcp-record-filter[data-filter="'+second+'"]');
            check((await feedback(a)).plate.includes('button_02_default.png'), 'Idle uses the native text plate');
            await a.hover();
            check((await feedback(a)).plate.includes('button_02_hovered.png'), 'Hover uses the native text plate');
            await page.mouse.down();
            check((await feedback(a)).plate.includes('button_02_pressed.png'), 'Pointer down uses the native pressed plate');
            await page.mouse.up();
            await page.mouse.move(0, 0);
            const selected = await feedback(a);
            check(await a.getAttribute('aria-pressed') === 'true' && await page.locator('.dcp-record-filter[aria-pressed=true]').count()===1,
                'Exactly one filter carries the selected state');
            check(selected.focused && selected.outline==='none' && selected.ring==='none' &&
                selected.underline==='none' && selected.plate.includes('button_02_hovered.png'),
                'Pointer selection changes its plate without a focus ring or underline');
            await require('./compact-ui.cjs').check({page,assert});
            await capture(page,{path:path.join(out,mode+'-'+width+'-filter-'+tab+'-pointer.png')});

            await b.evaluate(node => node.setAttribute('disabled','disabled'));
            await b.hover();
            check((await feedback(b)).plate.includes('button_02_inactive.png.png'), 'Disabled hover uses the installed inactive asset');
            await b.evaluate(node => node.removeAttribute('disabled'));
            await page.mouse.move(0, 0);
            await page.keyboard.press('Tab');
            const keyboard = await feedback(b);
            check(keyboard.focused && keyboard.outline==='none' && keyboard.ring==='dotted' &&
                keyboard.underline==='none' && keyboard.plate.includes('button_02_default.png'),
                'Keyboard focus is visible on the inactive plate without underlining the label');
            await page.keyboard.press('Enter');
            const changed = await feedback(b);
            check(changed.focused && changed.ring==='dotted' && changed.underline==='none' && await b.getAttribute('aria-pressed')==='true',
                'Keyboard activation retains the focus cue after rebuilding the filter row');
            await capture(page,{path:path.join(out,mode+'-'+width+'-filter-'+tab+'-keyboard.png')});
        }
    }
    await page.setViewportSize({width:1280,height:720});
    await page.evaluate(() => { document.documentElement.style.fontSize = '10px'; });
    await page.evaluate(() => Screens.CompanyProfileScreen.hide());
    report.cases.push({mode, name: 'company-profile-pointer-and-keyboard-focus-feedback', checks, status: 'passed'});
};
