import { encodeCustomerBarcode as encode } from "../JavaScript/customer-barcode.mjs";

// ブラウザ版と変換処理を共有し、呼び出し側には型付きの2引数を公開する。
export function encodeCustomerBarcode(
  postalCode: string | null | undefined,
  address: string | null | undefined,
): string {
  return encode(postalCode, address);
}
