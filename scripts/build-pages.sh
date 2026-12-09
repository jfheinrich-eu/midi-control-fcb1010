#!/bin/sh
set -eu

if [ "$#" -ne 1 ]; then
    printf '%s\n' 'Usage: sh scripts/build-pages.sh <new-output-directory>' >&2
    exit 2
fi

output_directory=$1
if [ -e "$output_directory" ] || [ -L "$output_directory" ]; then
    printf '%s\n' 'The output directory must not already exist.' >&2
    exit 2
fi

repository_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
mkdir -p -- "$output_directory/assets"
cp -- "$repository_root/site/index.html" "$repository_root/site/styles.css" "$output_directory/"
cp -- "$repository_root/docs/assets/project-logo.png" "$output_directory/assets/project-logo.png"
cp -- "$repository_root/docs/assets/midi-control-fcb1010-social-preview.png" "$output_directory/assets/social-preview.png"
cp -- "$repository_root/vscode-uno2-language/icon.png" "$output_directory/assets/icon.png"
