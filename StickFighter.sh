#!/bin/sh
printf '\033c\033]0;%s\a' StickFighter
base_path="$(dirname "$(realpath "$0")")"
"$base_path/StickFighter.x86_64" "$@"
