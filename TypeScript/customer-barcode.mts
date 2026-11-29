// 組み込み時の注意
// 住所は町域名以降を入力する。町域の照合が必要な場合は呼び出し側で行う。
// 住所の文字列が不正な場合にHTMLを組み立てる必要はない。戻り値は表示側で文字列として設定する。
// 漢数字の積算は整数精度を保つためBigIntを使う。英字はCC1〜CC3と数字の組み合わせに展開する。
// 戻り値の小文字 a〜h はフォント用の制御コードで、住所に含まれる英字の大小とは区別する。

const symbols = "0123456789-abcdefgh";
const digits = "〇一二三四五六七八九";
const units: Record<string, bigint> = { 十: 10n, 百: 100n, 千: 1000n, 万: 10000n };

function normalize(value: string): string {
  return value.normalize("NFKC").replace(/[‐‑−]/g, "-");
}

function kanjiNumber(text: string): string {
  let total = 0n, section = 0n, digitsBeforeUnit = "";
  for (const c of text) {
    if (!(c in units)) {
      digitsBeforeUnit += digits.indexOf(c === "零" ? "〇" : c);
    } else {
      if (c === "万") {
        section += BigInt(digitsBeforeUnit || "0");
        total += (section || 1n) * 10000n;
        section = 0n;
      } else {
        section += BigInt(digitsBeforeUnit || "1") * units[c];
      }
      digitsBeforeUnit = "";
    }
  }
  return /[十百千万]/.test(text)
    ? String(total + section + BigInt(digitsBeforeUnit || "0"))
    : digitsBeforeUnit;
}

function extract(address: string): string {
  const text = address.toUpperCase().replace(/[&/・.]/g, "")
    .replace(/[〇零一二三四五六七八九十百千万]+(?=丁目|丁|番地|番|号|地割|線|の|ノ)/g, kanjiNumber);
  let result = "";
  let previousNumber = false;
  // 連続英字や建物名は区切りにする。数字直後の単独Fは階数表記として除く。
  for (const token of text.match(/[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+/g) ?? []) {
    const number = /^[0-9]/.test(token);
    if (number || (/^[A-Z]$/.test(token) && !(token === "F" && previousNumber))) {
      result += token;
    } else if (result && !result.endsWith("-")) {
      result += "-";
    }
    previousNumber = number;
  }
  return result.replace(/-$/, "").replace(/(?<=[A-Z])-|-(?=[A-Z])/g, "");
}

/**
 * 郵便番号と町域名以降の住所から、フォント向けの印字文字列を返す。
 * 住所全体から呼ぶ場合は、あらかじめ町域名までを切り分ける。
 */
export function encodeCustomerBarcode(postalCode: string | null | undefined, address: string | null | undefined): string {
  const zip = normalize(postalCode ?? "").trim().replace(/^〒\s*/, "");
  const afterTown = normalize(address ?? "").trim();
  if (!/^[0-9]{3}-?[0-9]{4}$/.test(zip) || zip.endsWith("00") || !afterTown) {
    return "";
  }

  const expanded = extract(afterTown).replace(/[A-Z]/g, letter => {
    const offset = letter.charCodeAt(0) - 65;
    return "abc"[Math.floor(offset / 10)] + String(offset % 10);
  });
  // 13コード目で英字の制御コードだけが残ることがある。
  const payload = zip.replace("-", "") + expanded.slice(0, 13).padEnd(13, "d");
  const sum = [...payload].reduce((total, c) => total + symbols.indexOf(c), 0);
  return "<" + payload + symbols[(19 - sum % 19) % 19] + ">";
}
