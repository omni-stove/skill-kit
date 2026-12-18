#!/bin/sh
# Usage: scan.sh <story file>
# Fixes the story file in place through author-format.sh at the repo root when it
# exists, then prints the checks to run on the file and, grouped by check as
# <line number>:<line>, the lines that call for one, with those author-format.sh prints.
set -eu
[ $# -eq 1 ] || { echo "usage: scan.sh <story file>" >&2; exit 2; }
. "$(dirname -- "$0")/../../local-path.sh"
. "$(dirname -- "$0")/../../../../../shared/refs/prompt.sh"
f=$(local_path "$1")
[ -f "$f" ] || { echo "scan: no such file: $f" >&2; exit 1; }
fmt=
[ ! -f author-format.sh ] || fmt=$(sh author-format.sh "$f")

list() {
  [ -z "$2" ] || printf '%s:\n%s\n\n' "$1" "$2"
}
narration() {
  grep -nE "$1" "$f" | grep -vE '^[0-9]+:(「|『)' || true
}

prompt checks
list "のだ or のである ending" "$(narration '(のだ|のである|のだった|のであった)。')"
# 」という names a phrase rather than attributing a line.
list "speech verb" "$(grep -nE '」と[^。]*(言|続け|答え|告げ|問|返し|呟|叫|囁)' "$f" | grep -vE '」とい(う|った)' || true)"
list "intensifier" "$(narration '途方もな|とてつもな|恐ろしいほど|圧倒的|曇りもな|寸分|一寸の狂い|完璧|完全に|極めて|凄まじ|底知れ|限りな|この上な|あまりに')"
# Counts bytes under LC_ALL=C, three to each kana, kanji or 、: two commas whose three
# phrases average 8 chars or fewer count as around short phrases.
list "comma" "$(LC_ALL=C awk '!/^(「|『)/ {
  n = split($0, sent, "。")
  for (i = 1; i <= n; i++) {
    c = gsub(/、/, "、", sent[i])
    if (c >= 3 || c == 2 && (length(sent[i]) - 6) / 9 <= 8) { print NR ":" $0; next }
  }
}' "$f")"
list "named feeling" "$(narration '安堵|自己嫌悪|昂ぶ|高揚|恥じ|嬉し|悲し|寂し|切な|不安|焦り|苛立|怒り|憤|恐ろしかった|恐怖|絶望|後悔|罪悪感|喜び|愛おし|懐かし|虚し|込み上げ|こみ上げ|に襲われ|胸が(痛|締|詰|熱)')"
list "denial" "$(narration 'ではな(く|い。|かった。)|というより|でも.*でもなく|のとは違(う|った)。|わけ(では|でも|じゃ)な|(ない|なかった)。')"
list "how a voice or sound sounds" "$(awk '!/^(「|『)/ {
  s = $0
  gsub(/笑い声|銃声|本音|また(声|音)|みな声/, "", s)
  if (s ~ /(い|な|た)(声|音)|(声|音)は|声の(高さ|低さ|調子)|声が(尖|小さ|大き|遠|低|高|細|太|硬|弱|平|震|かす|掠|上ず|裏返)/) print NR ":" $0
}' "$f")"
list "detail of the setting" "$(narration '空調|エアコン|換気扇|室外機|リノリウム|蛍光灯|秒針|時計の(針|音)|消毒(液|薬)|冷蔵庫.*(唸|うな|音)|(埃|ほこり).*(舞|漂|浮)|遠く(で|から|に).*(犬|車|サイレン|クラクション|踏切)')"
[ -z "$fmt" ] || printf '%s\n' "$fmt"
