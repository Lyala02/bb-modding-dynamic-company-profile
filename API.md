# Company Profile API 1

DCP 0.13.1 exposes `::CompanyProfile` at API version 1. Root schema is 6. Use fresh campaigns and exact-build reloads. Other schema versions are rejected.

`hasCapability("company_profile_history_v1")` and `hasCapability("company_observed_contacts_v1")` are true.

`getCompanyProfile(companyUID, reportID)` returns a detached profile from that exact Current or Previous report, or null. It does not read newer private state. Fields: `ReportID`, `ReportDay`, `CompanyUID`, `Name`, `Focus`, `Status`, `FateDay`, `Captain` or null, and `History` of at most six entries. Captain fields are `PersonUID`, `Name`, `Style`, `Status`, `Day`, `Provenance`. History fields are `Kind`, `Day`, `Provenance`, `PersonUID`, `Name`, `PreviousPersonUID`, `PreviousName`, `Work`, `Result`. Unused fields are null. Captain status is `present`, `dead`, `escaped`, `unknown` or `departed`. Provenance is `authored`, `observed` or `reported`. Kind is `appointment`, `work`, `loss`, `rebuilding`, `recovery` or `ended`. An unproved individual fate remains `unknown` even when company-level evidence confirms destruction; an absent or mismatched binding proves neither death nor escape and identifies no engine cause.

`getObservedContacts()` returns `{Epoch, Day, Contacts}` for living, peaceful, visible resident captains within three hexes, or null if the world owner is stale or unready. Each contact is `CompanyUID`, `PersonUID`, `CompanyName`, `Name`, `Focus`. At most three contacts are returned. An admitted snapshot with no contacts has `Contacts=[]`; null means the snapshot was refused. Person UIDs are not player-roster or dossier UIDs. Reacquire and revalidate the current epoch, day and identities before consuming a contact; a published profile is not a live encounter handle.

`hasCapability("company_character_v1")` is true. `getCharacter()` and `getSummary().Character` return a detached table: `XPPercent` 0–10, `BarterPercent` 0–1, `WagePercent` −3–3, `FoodPercent` −5–0, `CompanyDay`, and `Rows`. Each row is `ID`, `Name`, `Status` (`progress`, `permanent`, `temporary`, `dormant`, `recovered`), `Progress`, `Goal`, `Effect`, `Since`, `Until`, `Detail`. The three built-in honour mirrors are the only honour entries in `Character.Rows`. Other earned honour effects appear in `Honours` and still contribute to the aggregate percentages. There is no trait writer. NPC wallets are not in this read.

Active registry rows are at most 24: the player, 15 residents, and 8 shared native/external observations. Closed full archives are 32, so a report has at most 56 rows. Rank runs up to the active assessed rows, not a fixed sixteen. External lifetime keys stop at 60. The four authored keys are extra and are not spent by a generated birth. The eight observation rows are one shared buffer, not a reservation per provider, and they are not permission to spawn.

An unresolved resident keeps its private resident reservation until positive reconciliation. Its published row is `unknown`, unranked, with the observed missing day in FateDay; this is not proof of destruction and does not open a vacancy. Those fifteen possible unresolved rows count against the 24 reserved/live rows, while ordinary closed/external unknown rows count against the 32 full archives. The Unknown filter can therefore contain up to 47 rows, still within the same 56-row report bound. A later private disappearance is not revealed through an older bulletin or an unrelated early update.

A company row adds `Focus` (a focus id or null) and `Standing` (plain text or null). Status may be `disbanded` as well as `active`, `destroyed` and `unknown`. Observed encounters are unchanged: four authored charter keys, current UID, peaceful, within three hexes.

## Optional integrations

Consumers queue after `mod_dynamic_company_profile` with Modern Hooks and check that `::CompanyProfile.APIVersion == 1` and the required capability is present. The executable [provider example](examples/company_provider.nut) demonstrates registration. The two runtime frameworks are Modern Hooks >=0.6.0 and MSU >=1.9.0.

- Dynamic Character Dossier lets DCP attach a character's Dossier UID to a company Chronicle participant. DCP uses `::Dossier.get(bro)` when available. It keeps its own participant UID and records `DossierUID = null` when a link is unavailable.
- Narrative Expansion uses the public company reads for report context and observed encounters. Its provider can record the company side of a completed story. Personal Chronicles and company records are independent.
- Tallies and Measures runs its own economy, work and equipment. Its ordinary gameplay can coexist with DCP without sharing account state or requiring this API.

## Public reads

| Call | Result |
| --- | --- |
| `hasCapability(id)` | Recognizes `company_history_v1`, `company_honours_v1`, `company_provider_v1`, `regional_companies_v1`, `company_rank_benefits_v1`, `company_passive_benefits_v1`, `company_observed_encounters_v1`, `company_character_v1`, `company_profile_history_v1`, `company_observed_contacts_v1`, `company_honour_effects_v1`. |
| `getCompanyProfile(companyUID, reportID)` | Detached profile from the exact retained Current/Previous report, with at most six history descriptors; null if unavailable. Never substitutes newer private facts. |
| `getObservedContacts()` | Detached current `{Epoch, Day, Contacts}`, at most three visible nearby peaceful resident captains; null on an unsafe or changed owner. |
| `getBenefits()` | Detached published rank qualification and unavailable-pay status; null while loading/unready. |
| `getObservedEncounters()` | Detached current `{Epoch, Day, Rows}` for at most four visible nearby authored companies; null in an unsafe/changed native owner. See below. |
| `getCompanies(page=0, filter="active")` | Detached published report page; filters active, destroyed, disbanded, unknown. Null while loading/unready. Does not refresh or publish. |
| `getCharacter()` | Detached character table, or null while loading/unready. Does not award, expire, save or draw. |
| `getSummary()` | Detached company presentation, counters, current members, honours and recent history; null while loading, unready, or if a getter changes the captured campaign/data/assets owner. Includes read-only `Passives={XPPercent,BarterPercent}` and `Character`. |
| `getChronicle(page=0, kind="all")` | Detached `{Page, PageSize=25, Total, Rows}`. Kinds: all, battles, contracts, people, stories. |
| `registerProvider(owner)` | Startup-only owner-bound facade. Unique lowercase letters, digits and underscores; at most 80 characters, eight external providers plus DCP's built-in rival owner. `dcp`, `native`, internal `dcp_ventures` / `dcp_living` and the already registered `dcp_rivals` owner are unavailable. |

Do not access `::DynamicCompanyProfile`, mutate returned presentation data expecting gameplay effects, or write `DCP.*` flags. IDs are campaign scoped. A brother's DCP UID is different from his optional DCD UID. A historical participant retains the name observed at the time.

## Current observed encounters (0.7)

`getObservedEncounters()` takes no arguments. It reads only the four authored charter slots, with positively matching saved company UID/native binding, native registry identity and the existing runtime owner flags. Resident charters also require the current physical lease and its generation; a stale or offscreen lease yields no row. Rows are sorted by company UID, with exactly `{UID, Charter, Name, Banner, Peaceful, Employer}`. Charter is `pale_sashes`, `iron_measure`, `cinder_hounds` or `red_account`; UID is a positive **company** identity, independent of brother/DCD IDs. Name is current plain text up to 96 UTF-8 bytes, Banner is the current validated native brush or empty string, Peaceful is the actual native `isAlliedWithPlayer()` boolean, and Employer is a current plain faction name up to 96 bytes or null. Only companies with Peaceful true are admitted, using native politics including its neutral-relation semantics; hostile companies yield no row. Courtesy producers must still revalidate peaceful admission immediately before settlement.

Every row requires a living noncombat party currently visible to the engine (`!isHiddenToPlayer()` and `player.isAbleToSee(party)`) within three native world hexes. No native IDs, coordinates, hidden troop/equipment/treasury data, historical first-meeting claims or promises are exposed. Missing, unknown, destroyed, mismatched or ownerless bindings yield no row. Loading, saving, tactical state, pending native combat, a changed world/player/flags/data/epoch/day, or changed admitted party evidence refuses the entire snapshot with null. An ordinary paused event is permitted: the reader does not require an empty menu stack or refresh the world.

This is a current observation, not a lease or historical report. Reacquire immediately before an effect and match the same current Epoch, Day, UID, Charter and peaceful admission; revalidate after load rather than caching an epoch. A changed/stale target must not consume a courtesy or item. Reads do not initialize, scan, reconcile, save, publish, allocate saved IDs or call RNG. This reader adds no saved observation fields; the current campaign root schema is 6. Stories remain owned by NE and use its existing single registered provider; this capability grants no party mutation or narrative effect.

## Permanent company benefits

With `company_passive_benefits_v1`, `getSummary().Passives` contains integer `XPPercent` (0-10) and `BarterPercent` (0-1). Each honour row also has `PassiveBonus`, a plain description or null. These are detached reads, not bonus setters. Three existing built-ins supply the benefits: ten victories and thirty company days give +5% experience each; ten completed contracts give +1 percentage point to company settlement buy/sell terms.

Benefits derive from first-earned company records and survive roster turnover. `Passives` describes earned entitlement; save/load callbacks suppress application. Barter adjusts buy/sell multipliers by one percentage point, not a guaranteed one-percent crown delta. They affect normal scaled XP awards and settlement prices; native caps, other modifiers and rounding remain authoritative. Fixed unscaled XP grants receive no added company multiplier. Rank qualification does not grant these benefits. The optional `company_honour_effects_v1` declarations share the same caps and existing slots.

## Provider facade

Register providers and honour definitions before the first campaign is started or loaded. Definitions are runtime data; earned honours retain their saved descriptions when a provider is absent. Registering a provider alone adds no campaign entry.

| Call | Contract |
| --- | --- |
| `getContext()` | Current integer campaign epoch, or null during loading/combat/unready state. Never save or cache across loads. |
| `defineHonour(localID, definition)` | Returns `owner_localID`. Definition has exactly Name, Description, Goal, Tier, Icon. Nine built-ins plus ten extension honours globally. |
| `defineHonourWithEffect(localID, definition, effect)` | With `company_honour_effects_v1`, registers the same descriptive fields and an earned effect. Requires exactly two integer fields, `XP` and `Barter`, with at least one nonzero. Returns an opaque persistent honour ID. Use the same `setProgress(context, localID, value)` call. |
| `setProgress(context, localID, value)` | Absolute nonnegative integer progress for this provider's defined honour. Progress cannot decrease. Returns whether it changed; stale/unready context returns false. Unchanged calls allocate no progress slot. Refusals leave the saved payload unchanged, including its observed day and first-earned honour dates. |
| `recordStory(context, entry)` | Exactly Instance, Title, Text, Participants. Returns true for a new accepted story and false for duplicates, stale/unready context or exhausted story capacity. |
| `getSummary()` | Same detached read as the public facade. |
| `registerCompany(context, party, localKey, initialEstimate)` | Claim an existing live native party for this provider's unique campaign charter. Returns its positive company UID, or null for a stale context, capacity refusal or conflicting binding/key. Repeating the same live party/key returns its existing UID without changing its estimate. |

Each provider owns 128 unique story Instance IDs per campaign. Accepted keys survive visible history pruning; when full, additional stories are refused rather than forgetting duplicate protection. Use one stable ID per actual campaign outcome. Repeated display or tooltip calls must never publish a story. Separate campaigns can reuse the same instance IDs.

Title and Name are bounded to 96 bytes; story Text to 600; honour Description to 240. All text is plain text: control characters, HTML angle brackets and BBCode square brackets are rejected. Unknown fields and unsupported types throw. Invalid input throws before admission; false means valid input was not newly accepted. Do not retry with a new ID to defeat duplicate or capacity checks.

Participants is an array of up to 24 distinct `{UID, Name, DossierUID}` rows. DossierUID is either a positive integer or null. Obtain DCP identities from `getSummary().Members`; store only plain snapshots. Provider submissions do not create actors, award native kills, alter renown/pay, or certify deaths. Publish a company consequence only after its actual native effects succeed. Company and personal story records are independent.

Goal is a positive signed native integer. The full `owner_localID` must fit the 80-character ID limit. Tier is Common, Notable, Renowned, Legendary or Mythical. Icon is a lowercase relative PNG path beginning `ui/`, without traversal or URL syntax, resolved below the game's `gfx/` directory. Providers must ship any custom icon at that exact path; 56px RGBA artwork with transparent padding follows the DCD convention. DCP supplies the copied approved border separately, around a smaller centre image. The ordinary `defineHonour` method grants recognition only.

For an honour with an effect, provide both `XP` (0–10) and `Barter` (0–1) as integers. Use an explicit zero for an unused channel, such as `{XP=2, Barter=0}`. At least one value must be nonzero. These contribute only when earned and share a total of 10% honour XP and one barter percentage point per company, including built-ins. An owner may register each local ID once across both methods. With an effect, the combined owner and local ID length must fit 30 characters. Keep those IDs, the goal and the two effect values stable across compatible addon builds. They determine which earned record qualifies for the effect, so changing a recipe starts a new qualification. When the exact declaration is unavailable, the earned description remains in the ledger and its effect is inactive. Retained awards and progress still count toward the existing saved limits. See [An Old Road Kept](modder/README.md#build-and-try-an-old-road-kept) for the runnable example.

New campaigns and same-build reload/rollback are supported. The epoch changes on load/reset; obtain a fresh context afterward. Functions, handles and actor references never belong in saved data. Provider operations are individual admissions, not a transaction that can roll back another mod's effects.

## Regional company contract

`getCompanies` returns exactly `{Page, PageSize=25, Filter, Total, Rows, ReportID, Day, Early, NextReport, Basis}`. Before the first report: ReportID 0, Day/NextReport null, empty Rows. Otherwise Day is the observed publication day, NextReport the normal weekly due day, and Early identifies a witnessed battle update. A time jump creates one report at the observed day. The live Overview renown can differ from the dated report score.

Each detached row has `{UID, Owner, Kind, Name, Banner, Registered, Status, FateDay, PlayerCredit, Score, Source, Employer, Region, Gap, Rank, Movement, Focus, Standing, News, Captain, History}`. Kind is player/native/addon. Status matches the selected filter. UID 1 is the player in the company namespace; company UIDs are independent of brother and DCD UIDs. Score is a nonnegative integer or null (unassessed). Source is Native Renown, Estimated Renown or Provider Estimate. Resident assessments summarize their retained force and company experience; ordinary native and external estimates retain their fading and verified battle adjustments. Active assessed rows have shared Rank 1–24. Movement is previous published rank minus current rank, or null for a new/unranked appearance. Closed rows have no rank. Gap marks rediscovery after an unknown period. FateDay is null for active rows, otherwise the observed fate/missing day; PlayerCredit requires confirmed hostile participation, player victory and actual destruction.

`Focus` is a saved focus id or null; `Standing` is plain dated report text or null. `News` is null or the detached finite descriptor `{Kind, Index, Work, Day}` for the latest **published** resident outcome. Kind 1/2 means success/setback, Index is 0–2, and Work is watch/escort/patrol/beast/undead/siege. Kind 3 means a terminal outcome, Index is 1–12 and Work is empty. Day is the actual outcome day, which may precede the bulletin day; terminal Day equals FateDay. These are account identifiers, not evidence of a native battle, a player contract, current employment or a current party. A normal bulletin captures them; a witnessed early bulletin does not reveal unrelated new offscreen outcomes. Opening a profile never consults later private work to replace published news.

Employer and Region are independently either null or `{Name, Day}` last observed by the player. They never mean a hidden current location/employer. No native binding IDs, coordinates, routes, troop/equipment/injury lists or internal unreported fates are exposed. Previously published company knowledge can remain active until the next normal report even after an offscreen internal loss. An early update reveals only its captured witnessed fates. Rows are plain snapshots; never use them as live actors.

Registration accepts only a real alive world party that resolves to the same object in the world's entity registry. Locations, the player and members of the native mercenary registry cannot be claimed by addons. Providers are responsible for registering parties they own. A saved party flag plus the matching record, native binding and provider charter establish a binding; a matching name/banner or reused entity ID alone never does. One party/UID cannot belong to two owners or keys. Confirmed destruction is terminal. A pruned flag or used charter is never permission to spawn/re-register a replacement.

`localKey` follows the ID rules above. `initialEstimate` is an integer from 0 through 1,000,000, accepted only at first registration and visibly labelled Provider Estimate. Subsequent scores use DCP's bounded fading and verified player-battle adjustments; there is no arbitrary score setter. The facade does not spawn, delete, pay or alter native reputation. Supply the party transiently, retain the returned UID only as campaign data, and obtain a fresh epoch after every load. DCP restores saved active native/UID ownership bindings during deserialization, including paused loads before the next world-manager tick. This does not publish a report, reassess fame, or restore an unknown gap; providers still obtain the current context before making writes.

Current limits are 24 active rows including the player: fifteen resident slots and one globally shared eight-row native/external observation buffer. There are 32 closed/unknown full archives, at most 56 rows per report, 64 lifetime owner/charter keys, and current plus previous report snapshots. The sixty external keys and four authored keys are separate from the fifteen reusable resident-slot mappings; generated births do not spend external keys. Refused registration never evicts an active party. Charter tombstones and the monotonically allocated company UID survive archive pruning. Same-build saves store the registry in the compact MSU campaign envelope; root schema 6 / companies schema 1. There is no earlier-schema migration. Four authored terminal summaries remain protected through archive pruning. Shared-buffer admission is best effort, not eight reserved rows per provider. A destroyed company releases active space but retains its semantic key.

## Rank benefit read (0.3)

`getBenefits()` returns a detached plain table, or null while unready/loading. It never observes hidden parties, publishes a report, advances duration or grants an honour. `getSummary().Benefits` contains the same projection.

| Fields | Meaning |
| --- | --- |
| `ReportID`, `ReportDay`, `Rank`, `Competitors` | Current published basis, including only other active assessed companies. Rank/day can be null. |
| `TopDays`, `LeadDays` | Separate 0–7 observed-duration progress; day seven requires a confirming normal report. |
| `TopConfirmed`, `LeadConfirmed` | Most recent current qualification confirmation day, or null after qualification resets. |
| `TopActive`, `LeadActive` | Confirmed qualification still meets the published field/rank and live native renown gate. |
| `TopEarned`, `LeadEarned` | Immutable ledger membership. First-earned dates remain in `getSummary().Honours`. |
| `TopReason`, `LeadReason` | Plain explanation of the current qualification state. |
| `EligiblePercent` | Descriptive qualification tier: 0, 2 or 4; never additive. It is not a payment promise. |
| `PayAvailable`, `PayEnabled`, `ProspectivePercent`, `Reason` | False, false, 0 and an explicit unavailable message. No production pay module is shipped. |
| `RivalsEnabled` | Saved new-campaign additional-rivals choice. |

Top three needs shared rank <=3, at least four other active assessed published companies and both reported/current native renown >=2,500. Unique lead needs exactly one rank-one company and >=6,000 renown. A qualifying normal report starts the clock; seven qualifying observed daily intervals and a normal confirmation are required. Missing observations and live renown dips pause progress without crediting the gap. A newly published report that finds the company ineligible resets that tracker; early reports may reset but never start or confirm. A normal report more than seven days after the previous normal report restarts the hold. Honours remain earned after qualification is lost.

Native company assessments use valid original troop strength where available. Vanilla roaming mercenaries leave that field at zero, so DCP 0.3.2 uses their first valid observed troop strength instead. Initialization happens once; later losses, hiring or refills cannot reinitialize an established assessment. A company remains unassessed while neither native strength value is valid.

The four built-in companies share DCP's resident pool and ordinary native-manager party slots. Their internal admission does not relax the public facade's refusal of native-registry takeovers. Providers have no score or trait setter. The [player guide](docs/wiki/README.md) covers tactical content, recruitment and settings.

The public report contract includes bounded procedural company identities. A company may be represented by reports without a current world party. A dated report is never an encounter handle or proof of current presence; no private treasury, mission, state or coordinates are exposed.
