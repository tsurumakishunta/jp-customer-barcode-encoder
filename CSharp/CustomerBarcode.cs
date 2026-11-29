// 組み込み時の注意
// usesPostalCodeCsv が住所の入力範囲を決める。CSVなしなら町域名以降を渡す。
// CSV索引は初期化時に作り、行ごとの Encode で再利用する。括弧内の丁目条件は照合対象外。
// EncodeAddressPart は住所抽出から実行し、EncodeAddressNumber は抽出済みの英数字を扱う。
// NormalizePostalCode の空文字は付番対象外の印。入力チェック後だけ EncodeSymbols を呼ぶ。
// ToArabicNumber は単位を含まない漢数字の先頭ゼロを保持し、十・百・千・万を含む表記は数値化する。

using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;
using Microsoft.VisualBasic.FileIO;

namespace JapanPost.Barcode
{
    public sealed class CustomerBarcode
    {
        public const string FontFamily = "JP Customer Barcode";
        private const string Symbols = "0123456789-abcdefgh";
        private const int AddressLength = 13;
        private const string KanjiDigits = "〇一二三四五六七八九";
        private static readonly Regex KanjiNumber = new Regex(
            @"[〇零一二三四五六七八九十百千万]+(?=丁目|丁|番地|番|号|地割|線|の|ノ)");
        private static readonly Regex AddressTokens = new Regex(@"[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+");
        private readonly Dictionary<string, List<string>> towns = new Dictionary<string, List<string>>();

        // 住所B（町域名以降）が入力済みなら、郵便番号マスターは不要です。
        public CustomerBarcode() { }

        private readonly bool usesPostalCodeCsv;

        // 住所全体を入力する場合、日本郵便のUTF-8版CSVを初期化時に読み込む。
        // 3列目が郵便番号、7〜9列目が都道府県・市区町村・町域の漢字表記。
        public CustomerBarcode(string postalCodeCsvPath)
        {
            usesPostalCodeCsv = true;
            using (var parser = new TextFieldParser(postalCodeCsvPath, Encoding.UTF8))
            {
                parser.SetDelimiters(",");
                parser.HasFieldsEnclosedInQuotes = true;
                while (!parser.EndOfData)
                {
                    var row = parser.ReadFields();
                    if (row == null || row.Length != 15 || !Regex.IsMatch(row[2], @"\A[0-9]{7}\z"))
                        throw new FormatException("日本郵便のUTF-8版郵便番号CSVを指定してください。");

                    string town = row[8].Normalize(NormalizationForm.FormKC);
                    if (town.StartsWith("以下に掲載がない場合", StringComparison.Ordinal) ||
                        town.Contains("一円"))
                        continue;
                    // 括弧内の条件は町域名から外す。実際の丁目は住所Bに残す。
                    // 条件そのものの照合は呼び出し側で行う。
                    int qualifier = town.IndexOf('(');
                    if (qualifier >= 0)
                        town = town.Substring(0, qualifier);
                    if (town.Length == 0)
                        continue;

                    string prefix = NormalizeForMatch(row[6] + row[7] + town);
                    if (!towns.TryGetValue(row[2], out var prefixes))
                        towns.Add(row[2], prefixes = new List<string>());
                    if (!prefixes.Contains(prefix))
                        prefixes.Add(prefix);
                }
            }
        }

        // CSVありなら都道府県から始まる住所全体、CSVなしなら町域名以降を受け取る。
        public string Encode(string postalCode, string fullAddress)
        {
            // 不正な郵便番号や空欄は帳票に何も印字しない。
            string zip = NormalizePostalCode(postalCode);
            if (zip.Length == 0 || string.IsNullOrWhiteSpace(fullAddress))
                return "";
            if (!usesPostalCodeCsv)
                return EncodeAddressPart(zip, fullAddress);
            string address = NormalizeForMatch(fullAddress);
            // 同一郵便番号に複数の町域がある場合、短い接頭辞で誤って分割しない。
            string best = "";
            if (towns.TryGetValue(zip, out var prefixes))
            {
                foreach (string prefix in prefixes)
                {
                    if (prefix.Length > best.Length && address.StartsWith(prefix, StringComparison.Ordinal))
                        best = prefix;
                }
            }

            // マスターに一致しない住所は、町域境界を推測しない。
            if (best.Length == 0)
                return "";

            return EncodeAddressPart(zip, address.Substring(best.Length));
        }

        public static string EncodeAddressPart(string postalCode, string addressAfterTown)
        {
            string zip = NormalizePostalCode(postalCode);
            if (zip.Length == 0 || string.IsNullOrWhiteSpace(addressAfterTown))
                return "";
            return EncodeSymbols(zip, ExtractAddressNumber(addressAfterTown));
        }

        public static string ExtractAddressNumber(string addressAfterTown)
        {
            if (addressAfterTown == null)
                throw new ArgumentNullException(nameof(addressAfterTown));
            string address = Normalize(addressAfterTown).ToUpperInvariant();
            // これらの記号は区切りに置き換えず除去する。A&B は AB として扱う。
            address = Regex.Replace(address, @"[&/・.]", "");
            address = KanjiNumber.Replace(address, match => ToArabicNumber(match.Value));

            // 連続英字や地名は区切りにし、数字直後の単独 F は階数表記として扱う。
            var result = new StringBuilder();
            bool previousWasNumber = false;
            foreach (Match match in AddressTokens.Matches(address))
            {
                string token = match.Value;
                bool number = token[0] >= '0' && token[0] <= '9';
                bool singleLetter = token.Length == 1 && IsLetter(token[0]);
                if (number || (singleLetter && !(token == "F" && previousWasNumber)))
                    result.Append(token);
                else if (result.Length != 0 && result[result.Length - 1] != '-')
                    result.Append('-');
                previousWasNumber = number;
            }

            // 英字に接する区切りを除く。除去によって隣接した単独英字は残す。
            return Regex.Replace(result.ToString().Trim('-'), @"(?<=[A-Z])-|-(?=[A-Z])", "");
        }

        public static string EncodeAddressNumber(string postalCode, string addressNumber)
        {
            string zip = NormalizePostalCode(postalCode);
            if (zip.Length == 0 || string.IsNullOrWhiteSpace(addressNumber))
                return "";
            string number = Normalize(addressNumber).Trim().ToUpperInvariant();
            if (!Regex.IsMatch(number, @"\A[0-9A-Z-]*\z"))
                return "";
            return EncodeSymbols(zip, number);
        }

        private static string EncodeSymbols(string zip, string number)
        {
            // 英字は制御コードと数字に展開してから13コードで切る。
            var field = new StringBuilder(AddressLength + 1);
            foreach (char c in number)
            {
                if (IsLetter(c))
                {
                    int offset = c - 'A';
                    field.Append((char)('a' + offset / 10));
                    field.Append((char)('0' + offset % 10));
                }
                else
                {
                    field.Append(c);
                }

                if (field.Length >= AddressLength)
                    break;
            }

            // 12コードの直後が英字なら、13コード目には制御コードだけを残す。
            if (field.Length > AddressLength)
                field.Length = AddressLength;
            string payload = zip + field.ToString().PadRight(AddressLength, 'd');
            // CC4による埋め草も含め、全20コードの合計を19の倍数にする。
            int sum = 0;
            foreach (char c in payload)
                sum += Symbols.IndexOf(c);
            // 合計がすでに19の倍数ならチェックデジットは0。開始・終了コードは加算しない。
            return "<" + payload + Symbols[(19 - sum % 19) % 19] + ">";
        }

        private static string NormalizePostalCode(string postalCode)
        {
            if (string.IsNullOrWhiteSpace(postalCode))
                return "";
            string zip = Normalize(postalCode).Trim();
            if (zip.StartsWith("〒", StringComparison.Ordinal))
                zip = zip.Substring(1).TrimStart();
            if (!Regex.IsMatch(zip, @"\A[0-9]{3}-?[0-9]{4}\z"))
                return "";
            zip = zip.Replace("-", "");
            if (zip.EndsWith("00", StringComparison.Ordinal))
                return "";
            return zip;
        }

        private static string Normalize(string value)
        {
            return value.Normalize(NormalizationForm.FormKC)
                .Replace('‐', '-').Replace('‑', '-').Replace('−', '-');
        }

        private static string NormalizeForMatch(string value)
        {
            // 住所B内の空白は住所表示番号の抽出時に区切りとして使う。
            return Normalize(value).Trim();
        }

        private static bool IsLetter(char c)
        {
            return c >= 'A' && c <= 'Z';
        }

        private static string ToArabicNumber(string value)
        {
            if (value.IndexOfAny(new[] { '十', '百', '千', '万' }) < 0)
            {
                var digits = new StringBuilder(value.Length);
                foreach (char c in value)
                    digits.Append((char)('0' + (c == '零' ? 0 : KanjiDigits.IndexOf(c))));
                return digits.ToString();
            }

            long total = 0;
            long section = 0;
            long digitsBeforeUnit = 0;
            checked
            {
                foreach (char c in value)
                {
                    switch (c)
                    {
                        case '万':
                            section += digitsBeforeUnit;
                            total += (section == 0 ? 1 : section) * 10000;
                            section = 0;
                            break;
                        case '千':
                        case '百':
                        case '十':
                            int unit = c == '千' ? 1000 : c == '百' ? 100 : 10;
                            section += (digitsBeforeUnit == 0 ? 1 : digitsBeforeUnit) * unit;
                            break;
                        default:
                            digitsBeforeUnit = digitsBeforeUnit * 10 + (c == '零' ? 0 : KanjiDigits.IndexOf(c));
                            continue;
                    }
                    digitsBeforeUnit = 0;
                }
                return (total + section + digitsBeforeUnit).ToString(CultureInfo.InvariantCulture);
            }
        }
    }
}
