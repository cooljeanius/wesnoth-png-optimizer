#!/bin/bash -l

branch="${3:-master}"
echo "Cloning Wesnoth ${branch}."
git clone \
    --depth 1 \
    --filter=blob:none \
    --sparse \
    --single-branch --branch "${branch}" \
    -c advice.detachedHead=false \
    https://github.com/wesnoth/wesnoth \
    /wesnoth
(cd /wesnoth && git sparse-checkout set --no-cone /utils/woptipng.py)
echo "Wesnoth repository is ready."

echo ""
echo "Running woptipng with a threshold of $2..."
diagnostics=$(mktemp) || exit 1
trap 'rm -f "$diagnostics"' EXIT
if output=$(python -u /run-woptipng.py /wesnoth/utils/woptipng.py -d "$1" --threshold "$2" 2>"$diagnostics"); then
    { cat "$diagnostics"; printf "\n%s\n" "$output"; } | \
        grep -P '^(optimized.*)|(not replacing.*)|(Nothing optimized.*)|(\d+ of \d+ files optimized.*)$' || true
else
    status=$?
    cat "$diagnostics" >&2
    printf "%s\n" "$output" >&2
    echo "woptipng exited with status $status." >&2
    exit "$status"
fi

if printf "%s\n" "${output[@]}" | grep -Fxq "Nothing optimized"; then
    echo ""
    echo "All images are optimized within the given threshold."
    exit 0
else
    echo ""
    echo "Found unoptimized images above the optimization threshold."
    echo "See the logs from the woptipng tool."
    exit 1
fi
