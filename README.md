# AMOLED Script Hub

```lua
loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/zns0ss/amoled-hub@main/ScriptHubAMOLED.lua"))()
```

`raw.githubusercontent.com` carries a CDN copy that can lag a push by ~5 minutes; re-run the loader to pick up a new build.

Standalone script hub UI for Roblox executors. Pure Luau, single file, zero dependency on Nameless Admin.

```
ScriptHubAMOLED.lua    the hub (1 file, drop into your executor)
test/mock.lua          minimal Roblox API mock (Instance/Enum/services/task)
test/run.lua           boot + fire every registered UI handler
test/run3.lua          per-provider parse / url check
```

Run `lua test/run.lua` from this folder to smoke test outside Roblox.

## Load

```lua
loadstring(game:HttpGet("https://your.host/ScriptHubAMOLED.lua"))()
```

RightShift hides / shows the window.

## Live search

Typing narrows the visible list on every keystroke (client-side substring over title, author, game and provider),
then re-queries the provider once typing pauses for 450 ms. No need to type the exact game title — a fragment works.
Results are server-paginated: ScriptBlox 20/page (3814 pages live), RobloxScripts 24, RoScripts 20, so `NEXT` walks the rest.

## Minimize

The `-` button in the header (or RightShift) hides the window and leaves a 50x50 black square on screen.
Drag it anywhere, tap it to bring the hub back. RightShift toggles both ways.

The window caps at 560x500 and shrinks with the viewport (floor 280x330). The header keeps `provider` separated from the `-` `KEY` `X` control group.

## Palette (true AMOLED)

| token | value | use |
|---|---|---|
| base | `0,0,0` | window background (pure black, pixels off) |
| panel | `6,6,8` | header, modals |
| card | `11,11,14` | result cards |
| cardOn | `19,19,24` | hover, buttons, badges |
| line | `28,28,34` | strokes |
| text | `244,244,248` | primary |
| dim | `132,132,145` | secondary |
| faint | `84,84,96` | placeholders, descriptions |
| accent | `139,92,246` | violet, primary action |
| good / warn / bad | `52,211,153` / `251,191,36` / `244,63,94` | badges + toasts |

## Copy behaviour

`COPY` writes exactly this line to the clipboard:

```lua
loadstring(game:HttpGet("<raw url>"))()
```

Resolution order:

| entry source | result |
|---|---|
| loader line (`loadstring(game:HttpGet("..."))()`) — what ScriptBlox and RobloxScripts return | URL extracted, re-emitted in the same format |
| bare URL (`links.raw`, `rawScriptUrl`, `loadstring`, `script.roscripts.io/...`) | same format |
| inline code with no URL at all | the source itself is copied, toast says why |
| saved entry | the stored source is copied |

No loadstring is ever executed by `COPY`, and no clipboard API means the line opens in the viewer.

## Providers

| engine | list | search | key filter |
|---|---|---|---|
| ScriptBlox | `/api/script/fetch` | `/api/script/search` | `&key=0/1` |
| RobloxScripts | `/api/v1/scripts` | `&q=` | `&access=key` |
| RoScripts | `api.roscripts.io/v1/scripts` | `/v1/scripts/search` | `&key=0/1` |
| RScripts | `rscripts.net/api/v2/scripts` → `{scripts[], info.maxPages}` | `&q=` | `&noKeySystem=true` (keyed API only) |
| HaxHell | `/api/v1/scripts` | `/api/v1/search/scripts` | `&keySystem=false/true` |

`DEFAULT_RS_KEY` ships a working RScripts key, so the keyed API (`api.rscripts.net/v1`, 46k scripts, 20/page) is active out of the box — that is why `keyless`/`key` filters hit 26k vs 46k. `KEY` in the header replaces or clears it for the session. **The key sits in a public repo** — regenerate and swap the constant if it ever gets rate-limited.

`Parse` is defensive: it accepts `result.scripts`, `data[1]`, `data.item`, `data.scripts`, `info.maxPages`, `pagination.hasMore`, and splits `variants[]` into independent rows so saving one variant never overwrites a sibling.

## JOIN

`JOIN` never fires Roblox blind. The place id is resolved against
`apis.roblox.com/universes/v1/places/<id>/universe` first; if the id is not a real Roblox place
(universeId, listing id, patched entry) the hub shows a toast instead of letting Roblox throw
error 773 / "attempted to teleport to a place that is restricted". Valid ids go through
`TeleportAsync`, falling back to `Teleport`.

## Options

Tabs `PUBLIC` / `SAVED`, engine dropdown, search, filter cycle (All / Keyless / Key required),
pagination, card actions `RUN` `SAFE` `COPY` `SAVE` `JOIN` `DELETE`,
badges VERIFIED / KEY / PAID / UNIVERSAL / PC ONLY / SAVED, cached place thumbnails, toasts.

Dropped on purpose: the `supported` tab (it listed Nameless's own catalog and needs NA internals to exist).

## Storage

```
AMOLEDHub/saved/index.json     record index (keeps title, author, provider, placeId, imageUrl)
AMOLEDHub/saved/<hash>.lua     script source
AMOLEDHub/images/<hash>.png    thumbnail cache -> getcustomasset
```

## Notes

- Shapes verified against the live APIs, not guessed:
  - ScriptBlox puts the place under `game.gameId` (-1 when universal), returns `image` as a site-relative path, and its `script` field is already a `loadstring(game:HttpGet(...))()` line.
  - RobloxScripts exposes `accessType` (`free`/`paid`) and `author {username, verified}`.
  - RoScripts nests rows in `result.scripts`, uses `owner`, and ships 14-digit `placeId` numbers — floored before stringifying.
  - HaxHell hides everything in `flags` (`keySystem`, `isPaid`, `mobileSupported`) and `media.thumbnailUrl`.
- `rscripts.net/api/v2` sits behind a challenge page; when the body is not JSON the hub retries `api.rscripts.net/v1`, and failing that shows a request toast.
- ScriptBlox rate-limits hard; a 429 shows up as a request failure toast.
- Thumbnails need `writefile` + `getcustomasset`; without them cards show the gradient + initial fallback.
- `SAFE` compiles, then runs inside `pcall` and reports the runtime error. `RUN` fires straight into a thread.
- Global handle: `getgenv().AMOLEDHub` with `.refresh()`, `.open()`, `.close()`, `.hub`, `.providers`.
