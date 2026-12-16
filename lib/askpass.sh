#!/bin/sh
# sudo's password prompt as a window (SUDO_ASKPASS), for dm run by an AI
# agent, which has no terminal to type into. Prints what's typed; cancel
# makes sudo fail, and dm changes nothing.
exec zenity --password --title="dev-machines: password to apply changes" 2>/dev/null
