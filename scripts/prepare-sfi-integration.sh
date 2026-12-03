#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 2 ]]; then
  echo "Usage: $0 <system-integration-dir> <venv-dir>" >&2
  exit 2
fi

# The pinned harness and SDK already encode bonding amounts as BigInt and
# sign deploys using the upstream fee format.
root=$(cd "$(dirname "$0")/.." && pwd)
harness=$(cd "$1" && pwd)
venv=$(cd "$2" && pwd)
pin=$(sed -n 's/^SYSTEM_INTEGRATION_REF=//p' "$root/.github/oci-validation.env")
if [[ $(git -C "$harness" rev-parse HEAD) != "$pin" ]]; then
  echo "Expected system-integration revision $pin" >&2
  exit 1
fi
"$venv/bin/python" - "$harness/poetry.lock" <<'PY'
from importlib.metadata import distribution
import json
from pathlib import Path
import sys
try:
    import tomllib
except ImportError:
    import tomli as tomllib

with Path(sys.argv[1]).open("rb") as stream:
    packages = tomllib.load(stream)["package"]
expected = next(p for p in packages if p["name"] == "pyf1r3fly")["source"]["resolved_reference"]
installed = json.loads(distribution("pyf1r3fly").read_text("direct_url.json"))
if installed["vcs_info"]["commit_id"] != expected:
    sys.exit(f"Expected pyf1r3fly revision {expected}")
print(f"SFI integration client ready at {expected}")
PY
