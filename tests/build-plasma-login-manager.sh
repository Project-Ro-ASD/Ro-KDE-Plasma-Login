#!/usr/bin/env bash
# See build-rebuild.sh. Usage: build-plasma-login-manager.sh OUTPUT_DIR
exec bash "$(dirname "$0")/build-rebuild.sh" plasma-login-manager "${1:?output directory}"
