#!/bin/sh
# Sourced by the scripts that hold a text to the 「」 quotes of another:
#   . "$(dirname -- "$0")/../../../refs/quotes.sh"
#   lacking_quotes <file> <source> <first line> <last line>
# prints, as <line number>:<quote>, each quote in those lines of the source (- for stdin,
# last line 0 for its end) that the file does not hold word for word as many times.

# A quote left open at the end of a line counts as one up to there, so a line of dialogue
# that runs over several lines is still checked.
quotes() {
  LC_ALL=C awk -v o='「' -v c='」' -v from="$2" -v to="$3" 'NR >= from && (!to || NR <= to) {
    sub(/\r$/, "")
    while (i = index($0, o)) {
      $0 = substr($0, i)
      e = index($0, c)
      q = e ? substr($0, 1, e + length(c) - 1) : $0
      print NR "\t" q
      $0 = substr($0, length(q) + 1)
    }
  }' "$1"
}
lacking_quotes() {
  { quotes "$1" 1 0 | sed 's/^/h	/'; quotes "$2" "$3" "$4" | sed 's/^/w	/'; } |
    LC_ALL=C awk -F '\t' '
      { q = $0; sub(/^[hw]\t[0-9]+\t/, "", q) }
      $1 == "h" { have[q]++; next }
      have[q]-- <= 0 { print $2 ":" q }'
}
