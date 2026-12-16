# Dynamic Company Profile player wiki

Version **0.13.1** · Updated **16 December 2026**

Dynamic Company Profile records the company behind your brothers: its victories, contracts, losses, honours and lasting habits. It adds a company sheet and Chronicle, regional standings, **nine company honours**, earned company traditions and adversity, and **15 persistent resident companies** with captains, specialities and dated accounts. The residents share the normal mercenary population rather than adding another stream of roaming parties. DCP adds no player equipment or recruitment backgrounds.

## Contents

- [Installation and saves](#installation-and-saves)
- [The company screen](#the-company-screen)
- [The company record and Chronicle](#the-company-record-and-chronicle)
- [All nine company honours](#all-nine-company-honours)
- [Company traditions and costs](#company-traditions-and-costs)
- [Enemy expertise and recoverable fear](#enemy-expertise-and-recoverable-fear)
- [Regional standings and rank honours](#regional-standings-and-rank-honours)
- [The 15 resident companies](#the-15-resident-companies)
- [The four established charters](#the-four-established-charters)
- [Captains and company accounts](#captains-and-company-accounts)
- [Employment losses and rebuilding](#employment-losses-and-rebuilding)
- [Settings and optional integrations](#settings-and-optional-integrations)
- [Questions and limits](#questions-and-limits)
- [Images](#images)

## Installation and saves

Place the intact `mod_dynamic_company_profile-0.13.1.zip` in Battle Brothers' `data` folder. Install **Modern Hooks 0.6.0 or newer** and **MSU 1.9.0 or newer**. Keep only one version of each mod ZIP. Agent Bridge and developer review packages are not gameplay dependencies.

The supported preview setup is Battle Brothers **1.5.2.3 with all official DLC**. Start a **fresh campaign** and retain its exact mod packages with its saves. Older preview upgrades, mid-campaign removal and overhaul combinations are not supported. Back up and restore saves and their packages together.

DCP is standalone. Character Dossier, Narrative Expansion and Tallies are optional.

## The company screen

Choose **Company Profile** on the world-screen top bar. The world pauses while the sheet is open. Three tabs organize it:

| Tab | Contents |
| --- | --- |
| Company | Company name, origin, service age, Brothers, Victories, Contracts, Renown, earned honours, company traits and four recent Chronicle entries |
| Chronicle | Dated company accounts, with All, Battles, Contracts, People and Stories filters |
| Companies | Published regional standings, plus Destroyed, Disbanded and Missing records |

In Chronicle and Companies, the brighter button marks the current filter. Tab shows a dotted focus cue inside the button, and Enter or Space changes the filter.

Hover over a seal or trait for its effect, qualification and dates. The **lock** control shows or hides unearned qualifications; earned honours and active conditions normally take priority. It does not purchase or select a bonus.

Click a row in **Companies** to open that company's profile. The profile has its banner, reported status, renown assessment, speciality, named captain and retained accounts where known. It is a dated account, not a live roster or a map marker. Escape closes the profile before the parent sheet. Closing the parent restores the world's previous pause state.

## The company record and Chronicle

DCP records company-wide campaign battles, victories, defeats, withdrawals, current and best win streaks, casualty-free victories and the heaviest casualty loss. Arena battles and wins are counted separately and do not become ordinary campaign victories.

Membership records distinguish founders, hires, fallen brothers, dismissals and other departures. The peak roster includes permanent company members. A rename does not create a new member, and equal names do not merge two members. A guest is not treated as a permanent recruit.

Contract records distinguish acceptance, completion, failure and cancellation. Crowns received are actual recorded contract payments, with the largest completed contract retained. A payment promised in a dialogue is not already money received. Failed and cancelled contracts remain different outcomes.

The Chronicle keeps up to **512 recent company entries**. Select a recent entry on the Company tab to open that account in the Chronicle. Enter or Space activates the entry from the keyboard. Accounts can include the participating brothers. With Character Dossier installed, the record can associate those people with their individual careers. Filtering and reading preserve the recorded history.

## All nine company honours

Honours are dated accomplishments. Among the nine built-in honours, the three marked below grant a permanent numerical benefit. Rank and rival honours recognize deeds without adding contract pay. Optional addon honours with effects share the same overall limits of 10% honour experience and one settlement barter percentage point.

| Honour | Tier and qualification | Benefit |
| --- | --- | --- |
| ![First Blood honour](assets/first_victory.png) **First Blood** | Common · Win a campaign battle. | Recognition; no additional stat or contract-pay bonus. |
| ![A Proven Company honour](assets/ten_victories.png) **A Proven Company** | Notable · Win ten campaign battles. | +5% company experience. |
| ![Unbroken honour](assets/five_streak.png) **Unbroken** | Notable · Win five campaign battles in succession. | Recognition; no additional stat or contract-pay bonus. |
| ![A Word Kept honour](assets/ten_contracts.png) **A Word Kept** | Notable · Complete ten contracts. | +1 percentage point to buying and selling barter. |
| ![A Month Under Arms honour](assets/thirty_days.png) **A Month Under Arms** | Common · Remain in service for thirty days. | +5% company experience. |
| ![A Full Company honour](assets/twelve_members.png) **A Full Company** | Common · Reach twelve permanent company members. | Recognition; no additional stat or contract-pay bonus. |
| ![A Name Worth Hiring honour](assets/top_three.png) **A Name Worth Hiring** | Renowned · Hold a reported top-three place with four assessed competitors and 2,500 renown for seven observed days. | Recognition; no additional stat or contract-pay bonus. |
| ![First Among Free Companies honour](assets/unique_lead.png) **First Among Free Companies** | Legendary · Hold the unique reported lead with four assessed competitors and 6,000 renown for seven observed days. | Recognition; no additional stat or contract-pay bonus. |
| ![A Rival Laid Low honour](assets/rival_defeated.png) **A Rival Laid Low** | Renowned · Destroy one of the four chartered rivals in a victorious company battle. | Recognition; no additional stat or contract-pay bonus. |

The two experience bonuses combine to **+10% company experience**. The barter bonus is **one percentage point**, not an additional copy of a general 1% discount after all price calculations. It improves buying and selling settlement multipliers. The same honour shown among company traits is the same benefit, not a second application.

## Company traditions and costs

These company traits persist through roster turnover. New regular brothers receive the current company effect; a tradition is not tied to the first man who earned it.

| Trait | Qualification | Effect |
| --- | --- | --- |
| Careful Quartermasters | 12 casualty-free settled campaign victories and at least 30 company days | **5% lower normal provision use** |
| A Trusted Paychest | 20 completed contracts | **3% lower daily brother wages** |
| Blood-price Reputation | 20 verified direct combat deaths of company brothers during company days 1–100 inclusive | **3% higher daily brother wages**, permanently |

Company day is counted from the company's founding day, with its first day numbered one. Blood-price Reputation excludes dismissals, event sacrifices, guests, pets, rescued unconscious brothers and unproved disappearances or retreats. Deaths after day 100 do not fill that qualification.

Within DCP, A Trusted Paychest and Blood-price Reputation cancel to **zero net wage change** when both are present. They do not change recruitment, tryout, dismissal compensation or contract quotes. Careful Quartermasters changes ordinary consumption; it does not change food spoilage or the consequences of hunger. A brother or origin with zero consumption still consumes zero.

## Enemy expertise and recoverable fear

There are three separate expertise traditions: **Orc expertise**, **Undead expertise** and **Beast expertise**. Each requires both:

- **250 actual qualifying kills** credited to regular company brothers.
- **12 qualifying campaign victories** containing at least three original positive-experience enemies of that family and an actual regular-brother contribution.

Each earned expertise gives **+5% Hitpoint and armor damage against that family**. A target receives at most one DCP family-damage modifier. It does not grant accuracy, penetration or a general character-sheet damage increase. The three expertise traditions can coexist.

Kills by allied outsiders, dogs, guests or summoned actors do not qualify. Arena kills, repeated deaths of the same reanimated enemy and non-rewarding summoned enemies do not qualify. A withdrawal may preserve a real credited kill, but it does not create a victory.

The families are deliberate. Orc expertise does not include goblins. Living necromancers do not count as undead. Beast expertise includes the supported wild beasts, including Unholds, Lindwurms, Schrats, spiders, serpents, alps, the Kraken and Ifrits; it excludes hostile humans, Hexen, dogs, barbarian-held Unholds and spawned appendages or copies.

**Family-shy** is a temporary condition after two costly routs against the same family among that family's last six encounters within 30 days. A costly rout requires a defeat or withdrawal **with a verified direct company combat death**, and that family must be a strict majority of the original eligible hostile force. A clean withdrawal causes no fear.

While Family-shy, regular brothers have **−3 Resolve in battles predominantly against that family**, and the matching expertise is dormant. The condition ends after **14 days or two qualifying victories**, whichever comes first. It neither stacks nor refreshes while active. Recovery gives **14 days of immunity** before another episode can form; another episode needs fresh qualifying routs. The earned expertise resumes after recovery, and the history of the fear remains in the record.

## Regional standings and rank honours

Normal reports are published every **seven days**. Your published score is your native company renown at publication. Resident companies receive assessments of retained force and experience. Other observed companies have troop-strength or provider estimates. Reports show their date and rank movement; they do not claim current whereabouts.

An ordinary observed party's initial strength estimate is **100 + four times troop strength**, rounded to the nearest 25. Non-player assessments fade by **three points per elapsed day** between reassessments. A resident reassessment is **400 + 120 per retained human + 200 per equipment tier**. These estimates are a common standings measure, not a prediction of who would win a fight.

Equal scores share rank. To earn **A Name Worth Hiring**, hold a reported top-three place while both current renown and published score are at least **2,500**, with at least **four other assessed companies**. To earn **First Among Free Companies**, hold the **unique** lead with current and published renown at least **6,000**, again with four other assessed companies.

Both need **seven complete observed qualifying days and a confirming normal report**. A qualifying normal report starts the hold. Missing observations or a live renown dip pause accumulation; a published loss of qualification resets it. An overdue normal report can restart a hold. Early reports after a witnessed company destruction or captain loss can report that change, but cannot start or grant rank honours.

**Rank honours do not increase contract pay.** There is no active rank-pay option or player slider. The MSU sentence saying contract pay is unchanged is information, not a configurable bonus.

## The 15 resident companies

Each new campaign has **15 resident identities**. With Established charter companies enabled, four are authored charters and eleven are generated. With it disabled, all fifteen are generated. Generated companies draw distinct names from a curated northern mercenary naming pool and receive one of eight specialities:

| Speciality | Preferred employment | Typical front / supporting polearms / ranged / dogs |
| --- | --- | --- |
| **Undead hunters** · They take work around old graves and ruined settlements, where ordinary watchmen refuse to stay after dark. | Undead expedition | 40% / 20% / 40% / 0% |
| **Beast slayers** · They hire out to follow tracks away from the road, with dogs when the country allows it. | Beast hunt | 35% / 25% / 25% / 15% |
| **Greenskin fighters** · They seek employers troubled by orcs and goblins, and ask enough to replace the men such work costs. | Patrol | 55% / 25% / 20% / 0% |
| **Caravan guards** · Merchants hire them to stay with the carts, through the day's march and the night beside the load. | Caravan escort | 40% / 20% / 40% / 0% |
| **Border wardens** · They take boundary work: patrols, gates and the ground between two settlements. | Patrol | 35% / 30% / 35% / 0% |
| **Siege veterans** · They hire on to hold a breach, a wall or the ditch in front of one. | Siege support | 45% / 35% / 20% / 0% |
| **Pathfinders** · They sell knowledge of routes: where a column can pass and where it should not. | Patrol | 25% / 25% / 45% / 5% |
| **Disciplined generalists** · They take ordinary mercenary work and teach each replacement the same drill. | Watch duty | 40% / 30% / 30% / 0% |

These are composition preferences, not a promise that every visible party has those exact percentages. A company's retained soldiers, budget, equipment and the native strength allowance determine its actual force.

Residents use the **ordinary native mercenary party slots**. A company can be represented by a real world party when the normal population has an eligible birth. When safe and unseen at a settlement after at least seven days of representation, it can return to its retained resident account. It does not exist as two independent armies, and being placed in a world slot does not heal or refill it for free.

Unknown company bindings retain their identity and reserve their place. The mod does not guess that a missing party was destroyed. Destroyed or disbanded companies do not return under the same identity. Vacancies can receive a new generated company after at least **seven days**, with at least **14 days between new resident births**. An ended authored charter is not recreated.

## The four established charters

The date is the earliest eligibility for an ordinary physical mercenary slot, not a guaranteed spawn date. Retained strength and paid replacements determine the actual company you meet. All residents initially begin with six humans rather than their eventual headcount ceiling.

| Charter | Earliest day | Captain at founding | Speciality and doctrine | Human / dog ceiling |
| --- | --- | --- | --- | --- |
| The Pale Sashes | 14 | Edmund Pell | Disciplined generalists; spear line, bows and supporting polearms | 12 / 0 |
| The Iron Measure | 21 | Harald Voss | Caravan guards; shield line, billhooks and crossbows | 14 / 0 |
| The Cinder Hounds | 35 | Rolf Keene | Beast slayers; spears and supporting weapons, with dogs exploiting openings | 14 / 2 |
| The Red Account | 50 | Osric Hale | Greenskin fighters; axes, two-handed weapons and duelists | 18 / 0 |

The Cinder Hounds initially retain one dog. Ordinary generated companies have a ten-human ceiling, and suitable dog-using specialities can retain up to two dogs. The day-based strength allowance can keep the realized force below its headcount ceiling.

Destroying one of these four charters in a victorious company battle earns **A Rival Laid Low**. A victory against an unrelated mercenary party does not fulfill that charter-specific honour. Losses, surviving men, dogs, loot and later rebuilding stay with the company rather than resetting when it reappears.

## Captains and company accounts

Each resident has one named captain. He occupies an existing human troop slot when the company is physically present; he is not a free additional fighter. Captain identity survives a name change and is separate from the company's banner or world party.

Captains have one of three styles. These affect employment preferences, not a hidden player combat aura:

| Style | Employment tendency |
| --- | --- |
| Cautious | Watch and escort weights ×1.25; beast, undead and siege weights ×0.75 |
| Methodical | The company's preferred assignment weight ×1.25 |
| Opportunistic | Highest-paying eligible work per base day gets weight ×1.25 |

The adjusted positive weights are normalized for the assignment draw. Profiles contain the company's practice and the captain's voice, followed by up to **six retained accounts** such as appointments, work, losses, rebuilding and recovery. A recovery records that the company has returned to the field.

An account is marked by what it represents: authored background, reported employment, or an observed outcome. A reported job is not proof that the company fought a particular native battle. A captain listed as unknown is not confirmed dead. A company surviving a fight can lose or replace its captain; succession chooses an existing surviving human, not an invented extra recruit. A destroyed company alone does not prove the old captain's individual death.

DCP's company sheet is for reading these accounts. It does not provide a button to hire a whole company or recruit its captain into your roster. Optional NE encounters can use nearby, visible, peaceful charter contacts without turning old reports into live map tracking.

## Employment losses and rebuilding

Residents take six kinds of employment. Base duration excludes added travel time. Pay and danger below are design baselines for the resident account; the final itinerary, focus, captain, treasury and equipment tier modify the outcome.

| Assignment | Base days | Base fee | Base danger | Travel |
| --- | --- | --- | --- | --- |
| Watch duty | 4 | 280 crowns | 28% | Local |
| Caravan escort | 6 | 420 crowns | 34% | Nearby settlement route |
| Patrol | 5 | 360 crowns | 42% | Nearby settlement route |
| Beast hunt | 7 | 520 crowns | 58% | Nearby settlement route |
| Undead expedition | 8 | 560 crowns | 64% | Nearby settlement route |
| Siege support | 7 | 500 crowns | 56% | Nearby settlement route |

These jobs **do not complete your contracts, reveal or clear your camps, or claim player rewards**. Their outcomes belong to the resident company's account. They can earn money and experience, lose men, rebuild, disband or be destroyed while you are elsewhere.

For readers who want the underlying balance rules:

- Off-duty daily cost is **humans × (5 + twice equipment tier) + dogs × 2** crowns. Physical companies also continue paying daily costs.
- The itinerary budget scales the base fee by **185%** and by actual duration divided by base duration. A successful assignment pays its budget; a light setback pays half; a heavy setback pays nothing.
- Preferred work lowers danger by the speciality's risk adjustment. Each equipment tier lowers danger by four points. Insufficient payroll adds twelve; fewer than five humans adds ten. Final danger is clamped to **5–80%**. A draw in the lowest third of that danger causes a heavy setback; the remaining danger interval is a light setback.
- A light setback costs one human. A heavy setback costs at least two or half the current humans, whichever is greater, and can cost one dog. The company can be destroyed by those losses.
- Successful work grants eight account experience, a setback four. Equipment tiers become possible at **80 and 220 experience**, with upgrade costs of **2,500 and 5,000 crowns** and a retained seven-day payroll reserve.
- Replacements and restored strength cost money. After reported employment, at most one human is hired per spending step for **200 + 80 per tier** crowns; a dog costs **80**. Replacement is also bounded by a day-based strength allowance, **150 + campaign day**, capped at **330** native strength points.
- At physical employment, the native hiring path can add up to two paid humans, or a dog if no human can be added. Returning to a resident account preserves real remaining strength and loot. A party reduced to dogs keeps its real slot until human recruitment or a proven ending; it does not simultaneously perform human work elsewhere.
- A heavy setback enters a seven-day rebuilding period. An empty purse can cause attrition and eventual disbanding. A new company filling a vacancy is a different company, not resurrection.

The exact fixed rolls are campaign-owned, so opening a profile or reloading does not reroll an assignment for a better outcome. Visibility and safe world-state rules govern when a resident can change its physical representation; the documentation's formulas do not grant omniscient tracking of those changes.

## Settings and optional integrations

MSU has one gameplay setting: **Campaign → Established charter companies**, enabled by default. It chooses whether the four authored charters occupy four of the fifteen resident identities. Their earliest eligible days are 14, 21, 35 and 50. It adds no extra mercenary party slots. The choice is stored with a **new campaign**; changing it does not rewrite an existing campaign's residents.

The **Rank honours are descriptive. Your contract pay is unchanged.** line is informational. Rank pay is unavailable, and there is no working pay slider to configure.

Character Dossier can link company participants to individual dossiers. Narrative Expansion can read public company traits, add genuine company story outcomes and stage nearby charter encounters. Tallies is optional and owns its own currency, work and equipment. Optional stories cannot manufacture the native combat deaths, contracts or kills needed for DCP traditions.

## Questions and limits

**Why is a company Missing?** Its current identity or fate could not be confirmed. That does not prove destruction and does not grant a rival-defeat honour.

**Why did a defeated company return with fewer men?** Survivors and losses persist. It must pay for replacements instead of receiving a fresh full roster.

**Why has a day-14 charter not appeared?** That is an eligibility date. It still needs an available ordinary slot, a suitable place and its retained force.

**Why did I receive no extra contract pay for first place?** Rank pay is unavailable. The rank honour recognizes the achievement; its tooltip does not promise a payment modifier.

**Why did expertise stop helping against one enemy family?** Check Family-shy. The matching expertise resumes after the condition ends; other earned expertise remains available against its own family.

**Do resident jobs remove targets from my map?** No. Their reported employment does not clear your contracts or camps.

**Can I turn residents into a second allied army from the company screen?** No. The screen is a history and standings view. Normal native world relations and party behavior remain in charge of a physical encounter.

## Images

The nine honour illustrations above are unchanged copies of artwork distributed with DCP. Their original mod paths and hashes are listed in `docs/wiki/sources.json` in the matching source archive. No extracted native banners, UI icons, character portraits, saves or private playtest screenshots are redistributed in this documentation bundle.
