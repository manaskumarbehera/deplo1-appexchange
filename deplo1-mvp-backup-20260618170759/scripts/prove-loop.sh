#!/usr/bin/env bash
#
# M0 — Prove the one loop from the terminal, before any UI or framework.
#   list orgs  ->  retrieve a component from SOURCE  ->  VALIDATE-ONLY deploy to TARGET
#
# This is the entire point of Deplo1-MVP. If this works against a real org, the
# foundation is real. Everything else is UI on top of these three sf commands.
#
# Usage:
#   scripts/prove-loop.sh                       # uses defaults below, validate-only
#   SOURCE=Deplo1Partner TARGET=devWise META='ApexClass:MyClass' scripts/prove-loop.sh
#   REAL=1 scripts/prove-loop.sh                # actually deploy (default is validate-only)
#
set -euo pipefail

SOURCE="${SOURCE:-Deplo1Partner}"      # internal demo source org (already authed in sf)
TARGET="${TARGET:-Deplo1Partner}"      # safe default: deploy back to the same org, validate-only
META="${META:-ApexClass}"              # metadata to move; e.g. 'ApexClass:Foo' or a whole type
WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

echo "==> 1. Orgs the sf CLI already knows about"
sf org list --json | node -e '
  const o = JSON.parse(require("fs").readFileSync(0, "utf8"));
  const rows = [...(o.result.nonScratchOrgs||[]), ...(o.result.scratchOrgs||[])];
  for (const r of rows) console.log("   - " + (r.alias || r.username) + "  (" + r.username + ")");
'

echo
echo "==> 2. Retrieve '$META' from SOURCE='$SOURCE'  ->  $WORKDIR"
sf project retrieve start --target-org "$SOURCE" --metadata "$META" --target-metadata-dir "$WORKDIR" --unzip --json >/dev/null
# --unzip extracts a metadata-format tree; deploy must point at the dir holding package.xml.
PKG="$(find "$WORKDIR" -name package.xml | head -1)"
DEPLOY_DIR="$(dirname "${PKG:-$WORKDIR/.}")"
echo "   retrieved files:"
find "$DEPLOY_DIR" -type f | sed 's/^/     /'

echo
if [[ "${REAL:-0}" == "1" ]]; then
  echo "==> 3. REAL deploy to TARGET='$TARGET'  (REAL=1 set)"
  DRYRUN=""
else
  echo "==> 3. VALIDATE-ONLY deploy to TARGET='$TARGET'  (set REAL=1 to actually deploy)"
  DRYRUN="--dry-run"
fi
sf project deploy start --target-org "$TARGET" --metadata-dir "$DEPLOY_DIR" $DRYRUN --json \
  | node -e '
    const o = JSON.parse(require("fs").readFileSync(0, "utf8"));
    const r = o.result || {};
    console.log("   status:", o.status === 0 ? "OK" : "FAILED");
    console.log("   components:", (r.numberComponentsDeployed ?? "?") + "/" + (r.numberComponentsTotal ?? "?"));
    if (r.numberTestErrors) console.log("   test errors:", r.numberTestErrors);
  '

echo
echo "==> Loop complete: list -> retrieve -> deploy. The MVP is UI around exactly these steps."
