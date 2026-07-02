#!/usr/bin/env bash
# Launcher for the obsidian MCP inside WSL (Hermes -> Obsidian vault from the phone).
#
# RUNTIME LIVES ON THE LINUX FS, NOT /mnt/c. obsidian-mcp is npm-installed natively at $DEST so
# WSL node isn't walking a Windows node_modules over 9p. The VAULT itself is the Windows copy at
# /mnt/c/.../second-brain -- read/written over 9p, which is fine for note ops (slower only on a
# full search-vault of ~56k files).
#
# GOLDEN-RESTORE SELF-HEAL: obsidian-mcp@1.0.6 rejects /mnt paths as "network/remote filesystem".
# We carry a one-line patch (CC-WSL-PATCH-v1) in build/main.js that whitelists /mnt as local disk.
# An npm reinstall would wipe it, so on each launch we verify the marker and restore the golden
# patched copy if it's gone -- the MCP never boots unpatched (which would fail vault validation).
set -euo pipefail

DEST="/home/mattm/.hermes/obsidian-mcp"
MAIN="$DEST/node_modules/obsidian-mcp/build/main.js"
GOLD="$DEST/main.js.golden"
VAULT="/mnt/c/Users/mattm/master-jarvis/second-brain"

# self-heal: if the /mnt whitelist patch is missing (e.g. after npm reinstall), restore golden
if [ -f "$GOLD" ] && ! grep -q CC-WSL-PATCH-v1 "$MAIN" 2>/dev/null; then
  cp "$GOLD" "$MAIN"
fi

# WRITE-BACK (Phase 2, 2026-07-02): capture tier. OBSIDIAN_CAPTURE=1 registers ONLY the 3 read
# tools + create-note + edit-note (CC-WSL-READONLY-v1). delete-note/move-note/add-tags/remove-tags/
# rename-tag/create-directory never register. edit-note 'replace' is blocked at the handler
# (CC-WSL-CAPTURE-v1), so append/prepend are the only edits; create-note refuses to overwrite an
# existing note and defaults new notes into Captures/. Net: from the phone/Discord you can create
# new notes and append to existing ones, but never overwrite, delete, or move. Set
# OBSIDIAN_ALLOW_WRITE=1 instead for full write (overrides capture mode).
export OBSIDIAN_CAPTURE=1

NODE="/home/mattm/.hermes/node/bin/node"
[ -x "$NODE" ] || NODE="/home/mattm/.local/bin/node"
[ -x "$NODE" ] || NODE="$(command -v node)"

exec "$NODE" "$MAIN" "$VAULT"
