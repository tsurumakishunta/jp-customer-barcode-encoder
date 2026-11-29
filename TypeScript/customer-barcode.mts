// 組み込み時の注意
// 変換規則と戻り値の仕様をJavaScript版と共有する。
// 型宣言は JavaScript/customer-barcode.d.mts。配布時は実行用 .mjs と相対配置を保つ。
// null と undefined は空欄。住所には町域名以降を指定する。

import { encodeCustomerBarcode as encode } from "../JavaScript/customer-barcode.mjs";

// ブラウザ版と変換処理を共有し、呼び出し側には型付きの2引数を公開する。
export function encodeCustomerBarcode(
  postalCode: string | null | undefined,
  address: string | null | undefined,
): string {
  return encode(postalCode, address);
}
