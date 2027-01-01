#!/usr/bin/env bash
# In the image: the Blood that blood_lib names, and the one before it while repositories still move.
# setup.sh says which of them `blood` is: 0.0.28 goes over to 0.0.29 when a workspace.blood names that, and 0.0.29 does not go back.
set -euo pipefail
. /opt/blood_lib/scripts/versions.sh
at=$HOME/none; mkdir -p "$at"; cd "$at"
for v in "$BLOOD_VERSION" ${BLOOD_BEFORE%% *}; do
    printf 'Workspace {\n    toolchain: "%s"\n    members: ["lib/ui_debug"]\n}\n' "$v" > workspace.blood
    /opt/blood_lib/scripts/setup.sh . quiet
    "$HOME/.local/blood/blood" --version | grep -F "blood $v "
done
cd /; rm -rf "$at" "$HOME/.cache"
