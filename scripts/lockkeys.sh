#!/bin/bash
# Prints "caps num" (0 or 1 each) whenever a lock light of the keyboard changes. The kernel sends no word of it
# and Wayland only tells the focused window, so this looks four times a second, without starting anything.
# Ends together with the shell, whose end of stdin closes.
while :; do
    base=
    for d in /sys/class/leds/*::capslock; do [ -e "$d/brightness" ] && base=${d%::capslock} && break; done
    old=
    while [ -n "$base" ] && read -r c 2>/dev/null < "$base::capslock/brightness" && read -r n 2>/dev/null < "$base::numlock/brightness"; do
        [ "$c $n" != "$old" ] && echo "$c $n" && old="$c $n"
        read -r -t 0.25; [ $? -gt 128 ] || exit 0
    done 2>/dev/null
    echo gone                 # no keyboard; look for one now and then
    read -r -t 5; [ $? -gt 128 ] || exit 0
done
