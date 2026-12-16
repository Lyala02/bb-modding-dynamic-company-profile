# Development

This source builds DCP **0.13.1**, save schema **6** and [public API 1](API.md). Start from the matching source tag or archive. The commands below work without Git history.

## Set up local inputs

- Use Python **3.12** with the Pillow pin in [requirements-dev.txt](requirements-dev.txt). The full offline gate verifies the checked-in art with Pillow.
- Have local `sq.exe`, `bbsq.exe` and `nutcracker.exe`. `sq.exe` compiles and runs the Squirrel tests. The other two extract the native script references from a licensed Battle Brothers installation.
- For UI tests, provide `node.exe`, a local Playwright module directory and its compatible headless Chromium executable. Node **24.21.0** and Playwright **1.62.1** were used for this release.
- Use the Battle Brothers **1.5.2.3** `data` directory with all official DLC and a single installed MSU **1.9.0** ZIP. The reference extractor reads this directory and writes below `artifacts/reference/`. Keep these extracts private. On Windows, use a short checkout path so the nested native UI paths fit older tools.

Run the commands from the source root. Use a fresh output directory for each validation run.

```powershell
python -B tools/research.py --game-data '<Battle Brothers data directory>' --tools '<directory containing bbsq.exe and nutcracker.exe>'
python -B tools/validate.py --sq '<path to sq.exe>' --output artifacts/offline/review
```

The validator compiles runtime and test scripts, runs the production Squirrel suite with the extracted game and MSU code, and checks art and native references. It writes `artifacts/offline/review/report.json` and the browser input `artifacts/fixture.json`. Finish this stage before starting the browser checks. `--msu` overrides `artifacts/reference/msu` if you keep an equivalent extract elsewhere.

## Check the UI and package a release

For standalone UI work, run without companion inputs. This uses the real DCP UI and checks the production-derived fixture in headless Chromium.

```powershell
python -B tools/browser.py --node '<path to node.exe>' --playwright '<path to node_modules/playwright>' --browser '<path to Chromium executable>' --output artifacts/browser/standalone
```

For a release, also check DCD and DCD plus Narrative Expansion. Use `ui/mods/dynamic_character_dossier` and `ui/mods/narrative_expansion_stage1` from matching install ZIPs, or those directories under `mod/` in matching source trees. These are QA inputs. The player setup still needs only the two frameworks.

```powershell
python -B tools/browser.py --node '<path to node.exe>' --playwright '<path to node_modules/playwright>' --browser '<path to Chromium executable>' --dcd-ui-root '<DCD UI directory>' --ne-ui-root '<NE UI directory>' --output artifacts/browser/review
python -B tools/package.py --offline artifacts/offline/review/report.json --browser artifacts/browser/review/report.json --output artifacts/packages/review
Get-FileHash artifacts/packages/review/mod_dynamic_company_profile-0.13.1.zip -Algorithm SHA256
```

Packaging requires the offline pass and a full three-mode browser report for the same current runtime, test inputs and fixture. The browser report records the loaded companion JS/CSS hashes and collects screenshots. The packager verifies the ZIP contents against `mod/` and writes the ZIP and entry hashes to `validation-summary.json` in a versioned subdirectory. Compare the runtime entry hashes if a toolchain's ZIP encoding differs. `.gitattributes` preserves the exact `mod/` bytes through Git checkout.

These commands operate in the source checkout and read installed references. The browser simulates bridge replies, and the Squirrel suite models engine behavior around extracted callbacks. A separate native smoke test establishes game behavior. `tests/agent_bridge/` retains native regression fixtures for maintainer use with the separate development tool.

## Find the code

| Area | Start here |
| --- | --- |
| Load order | `mod/scripts/!mods_preload/mod_dynamic_company_profile.nut` registers Modern Hooks and MSU, includes the modules and registers the UI. |
| Company history and benefits | `honours.nut` lists the nine honours, qualifications and effect channels. `core.nut` builds the ledger. `runtime.nut` observes native lifecycle and battle/contract outcomes. `character.nut`, `character_runtime.nut` and `passives.nut` compute and apply benefits. |
| Companies, captains and reports | `companies.nut` owns registry and report rules. `living.nut`, `living_defs.nut` and `captains.nut` hold resident policies. The `*_runtime.nut` adapters handle native leases, troop proof and event order. `encounters.nut` supplies current admitted contacts. |
| Saves and optional consumers | `persistence.nut`, `wire_validation.nut` and `compact_codec.nut` own the campaign save boundary. `api.nut` exposes detached reads and owner-bound registration. |
| Company screen | `ui.nut`, `mod/scripts/ui/screens/world/company_profile_screen.nut` and `mod/ui/mods/dynamic_company_profile/company.js` connect the native menu stack, guarded queries and renderer. |

Keep campaign identity across callbacks and exceptions. An unknown party or captain outcome does not establish a death or permit a replacement. Preserve native survivors, inventories and payments, and settle each observed event once. Keep current world observations separate from dated reports. Rank honours have no pay effect.

## Authoring and artwork

Follow the [modder guide](modder/README.md) for the built-in honour recipes and runnable add-on. The offline validator reads the recipe rows from that guide. [API 1](API.md#provider-facade) describes effect caps and saved ownership.

The [player guide](docs/wiki/README.md) owns player-facing mechanics. To update its HTML, use `node docs/wiki/build.cjs --source docs/wiki/README.md --output docs/wiki/index.html --marked '<path to node_modules/marked>' --repo . --ref v0.13.1 --root .`. Keep local paths in the source guide and refresh `docs/wiki/sources.json` for any changed referenced source or artwork.

The editable masters and export hashes live in `assets-source/`. The [frame record](assets-source/frames.json) and [code provenance](assets-source/code-provenance.json) attribute the shared Dossier material. Keep them with [LICENSE](LICENSE) and [NOTICE](NOTICE). Use `python -B tools/honour_assets.py` to check the nine honour composites.
