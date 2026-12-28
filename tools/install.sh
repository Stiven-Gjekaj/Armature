#!/bin/sh
# Build the package, install it on the phone, and open the app.
# Usage: install.sh [--debug]
# The phone is the ssh host PHONE of app.conf. The script waits until no
# other project uses the phone.
. "$(dirname "$0")/config.sh"
load_app
DEB=$("$TOOLS/deb.sh" "$@")
REMOTE="/tmp/$BUNDLE_ID.deb"
# dpkg runs postinst, and postinst shows the icon on the home screen.
"$TOOLS/phone.sh" run sh -c 'scp -q "$1" "$2:$3" && ssh "$2" "$4"' install "$DEB" "$PHONE" "$REMOTE" \
    "killall $APP_NAME >/dev/null 2>&1; dpkg -i $REMOTE >/dev/null && rm $REMOTE && open $BUNDLE_ID"
