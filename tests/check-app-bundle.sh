#!/bin/bash
# check-app-bundle.sh <XtouchPR.app | file.tipa> [--allow-other-version]: is everything the source needs in the built application? On macOS or Linux; needs only python3. See tests/bundle.py.
set -eu
exec python3 -I "$(dirname "$0")/bundle.py" "${1:?Pass the built XtouchPR.app directory or a .tipa}" "${@:2}"
