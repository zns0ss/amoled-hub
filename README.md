# AMOLED Script Hub

```lua
loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/zns0ss/amoled-hub@main/ScriptHubAMOLED.lua"))()
```

`raw.githubusercontent.com/zns0ss/amoled-hub/main/ScriptHubAMOLED.lua` works too, but its CDN copy lags a push by ~5 min.
jsDelivr is fresher; after pushing, purge it with `curl https://purge.jsdelivr.net/gh/zns0ss/amoled-hub@main/ScriptHubAMOLED.lua`.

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
| RScripts | `rscripts.net/api/v2/scripts` | `&q=` | `&noKeySystem=true` (keyed API) |
| HaxHell | `/api/v1/scripts` | `/api/v1/search/scripts` | `&keySystem=false/true` |

RScripts API key (optional, session only) switches to `api.rscripts.net/v1` with `Authorization: Bearer <key>`.

`Parse` is defensive: it accepts `result.scripts`, `data[1]`, `data.item`, `data.scripts`, `info.maxPages`, `pagination.hasMore`, and splits `variants[]` into independent rows so saving one variant never overwrites a sibling.

## Updater

`HUB_VERSION` lives at the top of the file and is printed next to the title.

Pipeline:

1. **version** — `GET api.github.com/repos/zns0ss/amoled-hub/commits?path=ScriptHubAMOLED.lua&per_page=1`,
   read from the **commit subject**. The API is never CDN-cached, so a push is visible instantly.
2. **download** — `cdn.jsdelivr.net/gh/zns0ss/amoled-hub@<that commit sha>/ScriptHubAMOLED.lua`.
   Pinning the sha makes the fetch immutable, so a stale `@main` can never be served.
3. **fallback** — if the API is rate-limited, both mirrors are polled and the highest `HUB_VERSION` wins.

On boot (2 s delay, silent) the check runs. If the remote build is newer, a toast appears with an `UPDATE`
button that downloads the new file and restarts the UI in place — no re-execute needed.

**Convention:** every push that ships a build must have a commit subject starting with `vX.Y.Z:`,
because that subject is what the updater reads.

```
getgenv().AMOLEDHub.version        -- running version (1.1.2)
getgenv().AMOLEDHub.updateState    -- { checked, available, remote, sha, source }
getgenv().AMOLEDHub.checkUpdate()  -- manual check, toasts either way
getgenv().AMOLEDHub.applyUpdate()  -- download + swap now
```

`AUTO_UPDATE = true` at the top of the file swaps builds without asking (once per session).

## Options

Tabs `PUBLIC` / `SAVED`, engine dropdown, search, filter cycle (All / Keyless / Key required),
pagination, card actions `RUN` `SAFE` `COPY` `SAVE` `JOIN` `DELETE`,
badges VERIFIED / KEY / PAID / UNIVERSAL / PC ONLY / SAVED, cached place thumbnails, toasts.

Dropped on purpose: the `supported` tab (it listed Nameless's own catalog and needs NA internals to exist).

## Storage

```
AMOLEDHub/saved/index.json     record index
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
