#!/bin/sh
# Usage: author-format.sh <story file>
# Copied to the repo root as author-format.sh and edited to the author's notation.
# Fixes in place, noting the count on stderr: indentation — one full-width space
# opens each narration line; lines opening with 「, 『, （, 【, 〖, 〔, ［, 〈 or 《 and
# the * separator get none; …… becomes ――; — and ─ become ―; a ― run of odd
# length gains one ―; ｜ becomes |; **bold** loses its asterisks; 。」 loses its
# period; ！／？ gets a full-width space after it unless 」, 』, ）, ― or the line
# end follows; a line of * or ◇ alone (***, * * *, ◇◇◇) becomes * with a blank
# line before and after it. Then lists, grouped by rule as `<line number>:<line>`,
# a 【】 past the first body line (only the file's opening 【】 starts a chapter),
# markdown, a blank line away from a separator, a separator at either end or without
# a blank line on each side, dialogue sharing its line, arabic numerals, and ruby
# outside |単語《ルビ》; prints nothing when there are none.
# A leading header of Memo:, Lead:, Source: and Subhead: lines, with the blank
# lines among and after them, is skipped.
# Same-speaker dialogue runs and the use of 『』 stay with the reader.
# Patterns use alternation, never a multibyte bracket, so any locale works.

# Never call the kit's format.sh from here: it runs this script in its place, so the two
# would call each other without end.
set -eu
[ $# -eq 1 ] || { echo "usage: author-format.sh <story file>" >&2; exit 2; }
f=$1
[ -f "$f" ] || { echo "author-format: no such file: $f" >&2; exit 1; }
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
# The check after this script follows author-rules.md, not this script: to keep a notation
# the lines below change (…… for one), delete its line here and write the notation there too.
awk '
BEGIN { hdr = 1 }
hdr && /^(Memo|Lead|Source|Subhead): / { line[++m] = $0; next }
hdr && m && $0 == "" { line[++m] = $0; next }
{ if (hdr) first = m + 1; hdr = 0; sub(/^(　| |\t)+/, "") }
/^(\*|◇|　| |\t)+$/ { $0 = "*" }
$0 != "" && !/^(「|『|（|【|〖|〔|［|〈|《|\*$)/ { $0 = "　" $0 }
{
  gsub(/(…)+/, "――")
  gsub(/—|─/, "―")
  gsub(/――/, "\003")
  gsub(/―/, "\003")
  gsub(/\003/, "――")
  gsub(/｜/, "|")
  while (match($0, /\*\*[^*]+\*\*/))
    $0 = substr($0, 1, RSTART - 1) substr($0, RSTART + 2, RLENGTH - 4) substr($0, RSTART + RLENGTH)
  gsub(/。」/, "」")
  gsub(/(！|？)+/, "&\001")
  gsub(/\001 +/, "\001")
  gsub(/\001(　|」|』|）|―)/, "\002&")
  gsub(/\002\001/, "")
  sub(/\001$/, "")
  gsub(/\001/, "　")
  line[++m] = $0
}
END {
  if (!first) first = m + 1
  for (n = 1; n <= m; n++) {
    s = (line[n] ~ /^\*$/) && n >= first
    if (s && n > first && line[n - 1] != "") print ""
    print line[n]
    if (s && n < m && line[n + 1] != "") print ""
  }
}' "$f" > "$tmp"
if ! cmp -s "$tmp" "$f"; then
  n=$(diff "$f" "$tmp" | grep -c '^>' || true)
  cat "$tmp" > "$f"
  echo "author-format: fixed $n line(s) of $f" >&2
fi
awk '
function hit(rule, n) { hits[rule] = hits[rule] n ":" line[n] "\n" }
{ line[NR] = $0 }
END {
  first = 1
  while (first <= NR && (line[first] ~ /^(Memo|Lead|Source|Subhead): / || first > 1 && line[first] == "")) first++

  for (n = first; n <= NR; n++) {
    s = line[n]
    if (s == "") {
      if (line[n - 1] !~ /^\*$/ && line[n + 1] !~ /^\*$/) hit("blank", n)
      continue
    }
    if (s ~ /^\*$/) {
      if (n == first || n == NR || line[n - 1] != "" || line[n + 1] != "") hit("separator", n)
      continue
    }
    if (s ~ /^【】$/ && n > first) hit("chapter", n)
    if (s ~ /^(　)?(#+ |[-*+] |> |```)/) hit("markdown", n)
    if (s ~ /^「/ && s !~ /」$/ || s ~ /。「|」「/) hit("dialogue", n)
    if (s ~ /[0-9]|０|１|２|３|４|５|６|７|８|９/) hit("numeral", n)
    t = s; gsub(/《/, "\001", t); gsub(/》/, "\002", t)
    gsub(/\|[^|\001\002]+\001[^\001\002]+\002/, "", t)
    if (t ~ /[|\001\002]|｜/) hit("ruby", n)
  }

  label["markdown"] = "markdown formatting"
  label["chapter"] = "【】 past the first body line"
  label["blank"] = "blank line away from a separator"
  label["separator"] = "separator at either end of the file or without a blank line on each side"
  label["dialogue"] = "dialogue sharing its line"
  label["numeral"] = "arabic numeral"
  label["ruby"] = "ruby outside |単語《ルビ》"
  split("chapter markdown blank separator dialogue numeral ruby", order, " ")
  for (i = 1; i in order; i++)
    if (order[i] in hits) printf "%s%s:\n%s", (shown++ ? "\n" : ""), label[order[i]], hits[order[i]]
}' "$f"
