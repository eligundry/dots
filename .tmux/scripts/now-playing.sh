#!/bin/bash
# Prints the playing track for the tmux status bar (see ~/.tmux/statusline.conf),
# prefixed with a Nerd Font icon. statusline.conf matches the icon: the Spotify
# logo gets a Spotify-green block, the music note the theme's green, and
# 💿😴 (nothing playing) stays muted on the bar.

# bash 3.2 (macOS) has no \u escapes, so these are UTF-8 bytes
spotify_icon=$'\xef\x86\xbc' # U+F1BC nf-fa-spotify
music_icon=$'\xef\x80\x81'   # U+F001 nf-fa-music
# Icons are followed by two spaces: Ghostty lets a Nerd Font icon spread into
# a following space cell, so with one it would touch the text.

if command -v playerctl &> /dev/null; then
  allowed_players=("spotify" "rhythmbox" "clementine" "chrome")
  format="$music_icon  {{artist}} - {{title}}"

  for player in "${allowed_players[@]}"; do
    if [[ "$(playerctl -p "$player" status)" == "Playing" ]]; then
      if [[ "$player" == "chrome" ]]; then
        format="$music_icon  {{title}}"
      elif [[ "$player" == "spotify" ]]; then
        format="$spotify_icon  {{artist}} - {{title}}"
      fi

      playerctl -p "$player" metadata --format "$format"
      exit
    fi
  done
fi

if command -v nowplaying-cli &> /dev/null; then
  # One call for every field (one line each): each nowplaying-cli run costs
  # ~90ms, and this script re-runs every second. With no session the fields
  # come back as "null".
  { read -r np_state; read -r np_title; read -r np_artist; read -r np_bundle; } \
    < <(nowplaying-cli get playbackRate title artist clientBundleIdentifier 2>/dev/null)
  # Spotify's now playing info can't be trusted: it reports a playbackRate of 0
  # while playing, no artist, and "Title • Artist" as the title. Spotify is
  # read with AppleScript below instead.
  if [ "$np_state" == "1" ] && [ "$np_bundle" != "com.spotify.client" ]; then
    np_icon=$music_icon
    if [ -n "$np_title" ] && [ "$np_title" != "null" ]; then
      if [ -n "$np_artist" ] && [ "$np_artist" != "null" ]; then
        echo "$np_icon  ${np_artist:0:30} - ${np_title:0:30}"
      else
        echo "$np_icon  ${np_title:0:60}"
      fi
      exit
    fi
  fi
fi

if command -v osascript &> /dev/null; then
  # Check Spotify
  spotify_output="$(osascript "$HOME/.tmux/scripts/spotify.applescript" 2>/dev/null)"
  spotify_is_playing="$(echo "$spotify_output" | jq '.state == "playing"' 2>/dev/null)"
  if [ "$spotify_is_playing" == "true" ]; then
    echo "$spotify_output" | jq -r --arg icon "$spotify_icon" '"\($icon)  \(.artist[0:30]) - \(.name[0:30])"'
    exit
  fi

  # Check Chrome tabs on music sites
  chrome_title="$(osascript "$HOME/.tmux/scripts/chrome-now-playing.js" 2>/dev/null)"
  if [ -n "$chrome_title" ]; then
    echo "$music_icon  ${chrome_title:0:60}"
    exit
  fi
fi

echo "💿😴"
