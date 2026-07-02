# obsidian-mcp — Hermes/WSL customizations

This is a Linux-native install of [`obsidian-mcp`](https://www.npmjs.com/package/obsidian-mcp)
(v1.0.6) that Hermes loads as an MCP server so Amo can reach the Obsidian second-brain vault
(`/mnt/c/Users/mattm/master-jarvis/second-brain`) from Telegram/Discord.

The upstream package is unmodified **except** for 4 patches applied to
`node_modules/obsidian-mcp/build/main.js`. Because `node_modules/` is gitignored (and would be
wiped by an `npm install`), the patched file is preserved as **`main.js.golden`** at the repo root.
The launcher self-heals: on each start it checks for the `CC-WSL-PATCH-v1` marker in the live
`main.js` and, if absent, restores `main.js.golden` over it — so the MCP never boots unpatched.

## The 4 patches (all marked in-file with `CC-WSL-*` comments)

1. **CC-WSL-PATCH-v1** — whitelists `/mnt/...` paths. Upstream rejects drvfs mounts as a
   "network/remote filesystem" and refuses to open the vault; this returns `null` (=local disk)
   for `/mnt/` paths so vault validation passes.

2. **CC-WSL-READONLY-v1** — tiered tool registration (this copy is a phone-facing surface):
   - `OBSIDIAN_ALLOW_WRITE=1` → full write (all 11 tools).
   - `OBSIDIAN_CAPTURE=1` → capture tier: read tools + `create-note` + `edit-note` **only**.
   - neither → read-only (`read-note`, `search-vault`, `list-available-vaults`).
   Dropped tools are never registered, so `tools/call` can't reach them either.

3. **CC-WSL-NOIDLE-v1** — neutralizes `ConnectionMonitor.start()` to a no-op. Upstream self-closes
   the server after 60s idle, which caused a ~213s adapter respawn flap under Hermes.

4. **CC-WSL-CAPTURE-v1** — two guards that make the capture tier blast-radius-minimal:
   - `edit-note` handler throws (`-32602`) on `operation:"replace"` in capture mode → append/prepend
     only, never whole-note overwrite. (`create-note` already refuses to overwrite an existing note.)
   - `create-note` handler defaults new notes into a `Captures/` folder when no folder is given, so
     phone/Discord captures land in one reviewable place (curation target).

## Launcher

`obsidian-wsl-launch.sh` sets `OBSIDIAN_CAPTURE=1` and execs the (self-healed) `main.js` against the
vault. Registered as the `obsidian` MCP server in `~/.hermes/config.yaml`.

## Restoring / re-patching after an upstream reinstall

`npm install` (or a version bump) replaces `build/main.js` and wipes the patches. The launcher's
self-heal restores `main.js.golden` automatically on next start. If you bump the upstream version,
re-apply the 4 patches to the new `main.js`, then refresh the golden: `cp node_modules/obsidian-mcp/build/main.js main.js.golden`.
