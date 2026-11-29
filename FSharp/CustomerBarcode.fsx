open System
open System.Text
open System.Text.RegularExpressions
open System.Globalization

let private symbols = "0123456789-abcdefgh"
let private normalize (value: string) =
    (if isNull value then "" else value).Normalize(NormalizationForm.FormKC)
        .Replace('‐', '-').Replace('‑', '-').Replace('−', '-')

let private kanjiNumber (m: Match) =
    let mutable total, section, digits = 0I, 0I, 0I
    let literal = StringBuilder()
    for ch in m.Value do
        match "十百千万".IndexOf(ch) with
        | -1 ->
            let digit = "〇一二三四五六七八九".IndexOf(if ch = '零' then '〇' else ch)
            digits <- digits * 10I + bigint digit
            literal.Append(char (48 + digit)) |> ignore
        | 3 ->
            section <- section + digits
            total <- total + (if section = 0I then 1I else section) * 10000I
            section <- 0I
            digits <- 0I
        | unit ->
            section <- section + (if digits = 0I then 1I else digits) * [|10I; 100I; 1000I|][unit]
            digits <- 0I
    // 単位のない漢数字は数字列として先頭ゼロを保持する。
    if literal.Length = m.Length then literal.ToString()
    else (total + section + digits).ToString(CultureInfo.InvariantCulture)

let private extract (address: string) =
    let cleaned = Regex.Replace(address.ToUpperInvariant(), "[&/・.]", "")
    let cleaned = Regex.Replace(cleaned, "[〇零一二三四五六七八九十百千万]+(?=丁目|丁|番地|番|号|地割|線|の|ノ)", MatchEvaluator kanjiNumber)
    let number = StringBuilder()
    let mutable previousNumber = false
    for token in Regex.Matches(cleaned, "[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+") do
        let value = token.Value
        let numeric = value[0] >= '0' && value[0] <= '9'
        let singleLetter = Regex.IsMatch(value, @"\A[A-Z]\z")
        // 数字直後の単独 F は階数の区切りとして扱う。
        if numeric || (singleLetter && not (value = "F" && previousNumber)) then
            number.Append(value) |> ignore
        elif number.Length > 0 && number[number.Length - 1] <> '-' then
            number.Append('-') |> ignore
        previousNumber <- numeric
    Regex.Replace(number.ToString().TrimEnd('-'), "(?<=[A-Z])-|-(?=[A-Z])", "")

/// 郵便番号と町域名以降の住所から印字用文字列を生成する。
let encode (postalCode: string) (address: string) =
    let zip = Regex.Replace((normalize postalCode).Trim(), @"\A〒\s*", "")
    let afterTown = (normalize address).Trim()
    if not (Regex.IsMatch(zip, @"\A[0-9]{3}-?[0-9]{4}\z")) || zip.EndsWith("00") || afterTown = "" then ""
    else
        let expanded = Regex.Replace(extract afterTown, "[A-Z]", fun m ->
            let offset = int m.Value[0] - int 'A'
            string ("abc"[offset / 10]) + string (offset % 10))
        // 展開してから切るので、最後のコードが英字の制御コードだけになる場合がある。
        let field = expanded.Substring(0, min 13 expanded.Length).PadRight(13, 'd')
        let payload = zip.Replace("-", "") + field
        let sum = payload |> Seq.sumBy (fun c -> symbols.IndexOf(c))
        "<" + payload + string (symbols[(19 - sum % 19) % 19]) + ">"
