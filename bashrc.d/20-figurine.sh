#!/bin/bash
#============================================================#
#  Feather-Operation - ASCII Art Login Banner
#  Displays hostname in stylish 3D ASCII art on shell login
#============================================================#

# Only show when interactive TTY and figurine is available
if [ -t 1 ] && command -v figurine >/dev/null 2>&1; then
  echo ""
  figurine -f "3d.flf" "$HOSTNAME" 2>/dev/null || figurine "$HOSTNAME"
  echo ""
fi
