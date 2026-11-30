#!/usr/bin/env bash
swaymsg "[app_id=firefox] focus" > /dev/null 2>&1 || exec firefox
