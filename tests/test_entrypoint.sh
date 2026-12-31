#!/bin/bash
set -eu

temp_dir=$(mktemp -d)
trap 'rm -f "$temp_dir/bin/git"; rmdir "$temp_dir/bin" "$temp_dir"' EXIT
mkdir -p "$temp_dir/bin" /wesnoth/utils
printf '#!/bin/sh\nexit 0\n' > "$temp_dir/bin/git"
chmod +x "$temp_dir/bin/git"
export PATH="$temp_dir/bin:$PATH"

cat > /wesnoth/utils/woptipng.py <<'PYTHON'
import os
import sys

scenario = os.environ["TEST_SCENARIO"]
if scenario == "error":
    print("optimizer failed", file=sys.stderr)
    sys.exit(7)

pid = os.fork()
if pid == 0:
    if scenario == "optimized":
        print("optimized  image.png  from 100 to 50, -50b, -50%", flush=True)
    print("imagemagick ", end="", flush=True)
    os._exit(0)
os.waitpid(pid, 0)
print("Nothing optimized" if scenario == "unchanged" else "1 of 1 files optimized")
PYTHON

check() {
    local scenario=$1 expected=$2 status output
    if output=$(TEST_SCENARIO="$scenario" bash /entrypoint.sh image.png 10 2>&1); then
        status=0
    else
        status=$?
    fi
    if [ "$status" -ne "$expected" ]; then
        printf 'Scenario %s: expected exit %s, got %s\n%s\n' "$scenario" "$expected" "$status" "$output" >&2
        exit 1
    fi
    case "$scenario" in
        unchanged) grep -Fxq 'Nothing optimized' <<< "$output" ;;
        optimized) grep -Fq 'optimized  image.png' <<< "$output" ;;
        error) grep -Fq 'optimizer failed' <<< "$output" ;;
    esac
}

check unchanged 0
check optimized 1
check error 7
