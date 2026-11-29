// 組み込み時の注意
// この宣言は隣にある .mjs の公開関数に対応する。実行コードは .mjs にある。
// null と undefined は空欄として扱う。住所は町域名以降を渡す。

/** 郵便番号と町域名以降の住所から印字用文字列を生成します。 */
export function encodeCustomerBarcode(
  postalCode: string | null | undefined,
  address: string | null | undefined,
): string;
