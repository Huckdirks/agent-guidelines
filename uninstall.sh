#!/bin/sh

exec sh "$(dirname "$0")/scripts/agent-links.sh" uninstall "$@"
