/** 郵便番号と町域名以降の住所から印字用文字列を生成します。 */
export function encodeCustomerBarcode(
  postalCode: string | null | undefined,
  address: string | null | undefined,
): string;
