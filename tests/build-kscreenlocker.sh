#!/usr/bin/env bash
# See build-rebuild.sh. Usage: build-kscreenlocker.sh OUTPUT_DIR
exec bash "$(dirname "$0")/build-rebuild.sh" kscreenlocker "${1:?output directory}"
