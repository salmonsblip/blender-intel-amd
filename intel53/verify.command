#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p logs
app="${1:-/Applications/Blender.app}"
CYCLES_AMD_VERIFY=1 "$app/Contents/MacOS/Blender" --background --factory-startup --python-exit-code 5 --python "$PWD/test.py" 2>&1 | tee logs/gpu.log
grep -q '^AMD_INTERSECT_OK ' logs/gpu.log
grep -q '^IMAGE_OK ' logs/gpu.log
echo 'AMD Metal intersection and image comparison passed'
