"""JP Customer Barcodeフォント向けの印字文字列を生成する。"""

# 組み込み時の注意
# CSVの有無で、住所全体または町域名以降を扱う。CSVは初期化時だけ読み込む。
# UTF-8 BOMはファイル読み込み時に除き、郵便番号は先頭ゼロを保持する文字列として扱う。
# 漢数字は対象語の直前だけ変換する。単位なしは数字列、単位ありは桁の加算として処理する。
# 負の剰余を使い、合計が19の倍数ならチェックデジットを0にする。

import csv
import re
import unicodedata

_SYMBOLS = "0123456789-abcdefgh"
_DIGITS = dict(zip("〇一二三四五六七八九零", "01234567890"))
_UNITS = {"十": 10, "百": 100, "千": 1000, "万": 10000}
_KANJI = re.compile(r"[〇零一二三四五六七八九十百千万]+(?=丁目|丁|番地|番|号|地割|線|の|ノ)")


def _normalize(value):
    return unicodedata.normalize("NFKC", value).translate(str.maketrans("‐‑−", "---"))


def _kanji_number(match):
    text = match[0]
    if not any(c in _UNITS for c in text):
        return "".join(_DIGITS[c] for c in text)
    total = section = digits = 0
    for c in text:
        if c == "万":
            section += digits
            total += (section or 1) * 10000
            section = digits = 0
        elif c in _UNITS:
            section += (digits or 1) * _UNITS[c]
            digits = 0
        else:
            digits = digits * 10 + int(_DIGITS[c])
    return str(total + section + digits)


def _extract(address):
    # 建物名などを区切りに変換し、数字直後の単独Fを階数表記として除く。
    text = _KANJI.sub(_kanji_number, address.upper().translate(str.maketrans("", "", "&/・.")))
    parts = []
    previous_number = False
    for token in re.findall(r"[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+", text):
        number = token[0] in "0123456789"
        if number or (re.fullmatch("[A-Z]", token) and not (token == "F" and previous_number)):
            parts.append(token)
        elif parts and parts[-1] != "-":
            parts.append("-")
        previous_number = number
    return re.sub(r"(?<=[A-Z])-|-(?=[A-Z])", "", "".join(parts).rstrip("-"))


class CustomerBarcode:
    """CSVありなら住所全体、CSVなしなら町域名以降の住所を扱う。"""

    def __init__(self, csv_path=None):
        self._towns = None
        if csv_path is not None:
            self._towns = {}
            with open(csv_path, encoding="utf-8-sig", newline="") as source:
                for row in csv.reader(source, strict=True):
                    if not row:
                        continue
                    if len(row) != 15 or not re.fullmatch("[0-9]{7}", row[2]):
                        raise ValueError("郵便番号CSVの形式が不正です")
                    town = _normalize(row[8])
                    if town.startswith("以下に掲載がない場合") or "一円" in town:
                        continue
                    town = town.split("(", 1)[0]
                    if town:
                        prefix = _normalize(row[6] + row[7] + town).strip()
                        self._towns.setdefault(row[2], []).append(prefix)

    def encode(self, postal_code, address):
        """空欄・形式不正・町域不一致の場合は空文字列を返す。"""
        code = re.sub(r"^〒\s*", "", _normalize(postal_code or "").strip())
        if not re.fullmatch(r"[0-9]{3}-?[0-9]{4}", code) or code.endswith("00"):
            return ""
        code = code.replace("-", "")
        address = _normalize(address or "").strip()
        if self._towns is not None:
            prefix = max((p for p in self._towns.get(code, []) if address.startswith(p)),
                         key=len, default="")
            if not prefix:
                return ""
            address = address[len(prefix):].strip()
        if not address:
            return ""

        def expand(match):
            offset = ord(match[0]) - ord("A")
            return "abc"[offset // 10] + str(offset % 10)

        # 英字の展開後に切り詰め、CC4も合計に入れてモジュラス19を計算する。
        field = re.sub("[A-Z]", expand, _extract(address))[:13].ljust(13, "d")
        payload = code + field
        check = -sum(_SYMBOLS.index(c) for c in payload) % 19
        return "<" + payload + _SYMBOLS[check] + ">"
