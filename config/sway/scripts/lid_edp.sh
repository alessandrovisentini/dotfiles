#!/bin/sh
# Fix for the screen flashing when reopening the lid.
[ "$(swaymsg -t get_outputs | grep -c '"name":')" -gt 1 ] && swaymsg 'output eDP-1 disable'
