#!/bin/sh
# Usage: endings.sh <story file>
# Prints, as <line number>:<sentence>, each run of four or more narration sentences in a
# row that end on the same form (だ or である, た, い, another verb's dictionary form), one
# group per run, then the narration sentences that end on a bare noun. A line opening with
# a bracket and a separator break a run. The form is read off the closing characters, so
# a rare word is taken for another form. Prints nothing when there are none.
set -eu
[ $# -eq 1 ] || { echo "usage: endings.sh <story file>" >&2; exit 2; }
. "$(dirname -- "$0")/../../local-path.sh"
f=$(local_path "$1")
[ -f "$f" ] || { echo "endings: no such file: $f" >&2; exit 1; }
# LC_ALL=C: awks differ in whether they count bytes or characters, so characters are cut
# by their lead byte, and patterns use alternation, never a multibyte bracket.
LC_ALL=C awk '
function width(s, i,  c) {
  c = substr(s, i, 1)
  return c < "\300" ? 1 : c < "\340" ? 2 : c < "\360" ? 3 : 4
}
function form(s,  c) {
  while (sub(/(。|！|？|!|\?|―|—|─|…|‥|、|　| |」|』|）|〉|》|】)$/, "", s)) ;
  if (s == "") return ""
  if (s ~ /(だろ|でしょ|たろ)う$/) return ""
  if (s ~ /(あなた|かなた|うた|ふた|くらい|ぐらい|せい|違い|匂い|臭い|笑い|戦い|願い|問い|誓い|勢い|呪い|救い|狙い|争い|迷い|祝い|類い|償い|使い|扱い|思い|想い)$/) return "noun"
  if (s ~ /(また|っけ)$/) return ""
  if (s ~ /さまよう$/) return "verb"
  if (s ~ /た$/) return "た"
  # 読んだ and 泳いだ are た; なんだ, 来るんだ and きれいだ are だ.
  if (s ~ /(な|の|た|る|い|う|く|す|つ|ぬ|ぶ|む|ぐ|―|—|─)んだ$/) return "だ"
  if (s ~ /んだ$/ || s ~ /(泳|注|継|脱|仰|塞|騒|急|繋|防|研|稼|嗅|漕|剥|薙|担|凌|削|紡|揺ら|和ら|つな|ふさ|そそ|かつ)いだ$/) return "た"
  if (s ~ /(だ|である|です)$/) return "だ"
  if (s ~ /い$/) return "い"
  if (s ~ /(よ|そ|ろ|こ|お|と|ど|も|の|ほ|ゅ|ょ)う$/) return s ~ /(ほ|よ)う$/ && s ~ /(の|な|る|た)(ほ|よ)う$/ ? "noun" : ""
  if (s ~ /(う|く|ぐ|す|つ|ぬ|ぶ|む|る)$/) return s ~ /(一つ|ひとつ|二つ|ふたつ|三つ|四つ|いくつ|ずつ)$/ ? (s ~ /ずつ$/ ? "" : "noun") : "verb"
  if (s ~ /(こと|もの|ため|はず|ところ|とき|まま|ども|たち|さま|ふり|つもり|ひとり|ふたり|あと|なか|まえ|そば|それ|これ|あれ)$/) return "noun"
  if (s ~ /(っくり|っきり|ったり|っぱり|んやり|ばかり|つまり|いきなり)$/) return ""
  if (s ~ /(み|り|き|え|ち|め|せ|け)$/) return s ~ /(だ|な|の|る|た|さ)(け|え|ち)$/ ? "" : "noun"
  c = substr(s, length(s) - 2)
  return index(kana, c) ? "" : "noun"
}
function close_run(  i) {
  if (last != "" && last != "noun" && n >= 4) {
    printf "%d sentences in a row ending on %s:\n", n, name[last]
    for (i = 1; i <= n; i++) print run[i]
    print ""
  }
  n = 0; last = ""
}
function sentence(s,  now) {
  sub(/^(　| |\t)+/, "", s)
  if (s == "") return
  now = form(s)
  if (now == "noun") nouns = nouns NR ":" s "\n"
  if (now != last) close_run()
  last = now
  run[++n] = NR ":" s
}
BEGIN {
  hdr = 1
  kana = "ぁあぃいぅうぇえぉおかがきぎくぐけげこごさざしじすずせぜそぞただちぢっつづてでとどなにぬねのはばぱひびぴふぶぷへべぺほぼぽまみむめもゃやゅゆょよらりるれろゎわをん"
  name["だ"] = "だ or である"; name["た"] = "た"; name["い"] = "い"
  name["verb"] = "the dictionary form of a verb"
}
{ sub(/\r$/, "") }
/^(　| |\t)*$/ || hdr && /^(Memo|Lead|Source|Subhead): / { next }
{ hdr = 0; line = $0; sub(/^(　| |\t)+/, "", line) }
line ~ /^(「|『|（|【|〖|〔|［|〈|《|\*|◇)/ { close_run(); next }
{
  out = ""; depth = 0; ruby = 0
  for (i = 1; i <= length(line); i += w) {
    w = width(line, i); c = substr(line, i, w)
    if (c == "《") ruby = 1
    if (!ruby && c != "|" && c != "｜") {
      # A 。 inside brackets ends no narration sentence.
      if (c ~ /^(「|『|（)$/) depth++
      if (c ~ /^(」|』|）)$/ && depth) depth--
      stop = c ~ /^(。|！|？)$/ && !depth
      if (ended && !stop) { sentence(out); out = "" }
      out = out c; ended = stop
    }
    if (c == "》") ruby = 0
  }
  sentence(out); ended = 0
}
END {
  close_run()
  if (nouns != "") printf "bare noun ending:\n%s\n", nouns
}' "$f"
