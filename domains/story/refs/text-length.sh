#!/bin/sh
# Sourced by the scripts that state how long a story text is:
#   . "$(dirname -- "$0")/../../../refs/text-length.sh"
#   text_length < <text>
# prints <count>字, the characters other than whitespace, for Japanese, else <count> words.
text_length() {
  _all=$(cat)
  # Bytes under LC_ALL=C, so any locale gives the same count; kana tells Japanese from English.
  if printf '%s' "$_all" | LC_ALL=C grep "$(printf '\343\201')" >/dev/null; then
    printf '%s字\n' "$(printf '%s' "$_all" | LC_ALL=C sed 's/　//g' | LC_ALL=C tr -d ' \t\r\n' | LC_ALL=C tr -d '\200-\277' | wc -c | tr -d ' ')"
  else
    printf '%s words\n' "$(printf '%s' "$_all" | LC_ALL=C wc -w | tr -d ' ')"
  fi
}
