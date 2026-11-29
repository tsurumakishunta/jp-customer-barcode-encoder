# 町域名以降の住所を入力し、JP Customer Barcodeフォント用の文字列を返す。
# 外部のソースやアセンブリを読み込まず、PowerShellと標準.NET APIで処理する。
function ConvertTo-CustomerBarcode {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)][AllowEmptyString()][string]$PostalCode,
        [Parameter(Position = 1)][AllowEmptyString()][string]$Address
    )

    $symbols = '0123456789-abcdefgh'
    $zip = $PostalCode.Normalize('FormKC') -replace '[‐‑−]', '-'
    $zip = $zip.Trim() -replace '\A〒\s*', ''
    if ($zip -notmatch '\A[0-9]{3}-?[0-9]{4}\z' -or $zip.EndsWith('00') -or
        [string]::IsNullOrWhiteSpace($Address)) { return '' }
    $zip = $zip.Replace('-', '')

    # 指定語の前にある漢数字のみを変換する。数字の並びに単位がなければ先頭ゼロを保つ。
    $normalized = $Address.Normalize('FormKC').ToUpperInvariant() -replace '[‐‑−]', '-'
    $normalized = $normalized -replace '[&/・.]', ''
    $normalized = [regex]::Replace($normalized,
        '[〇零一二三四五六七八九十百千万]+(?=丁目|丁|番地|番|号|地割|線|の|ノ)', {
        param($match)
        $kanji = $match.Value
        $total = $section = $digits = [bigint]0
        $literal = ''
        $units = @{ '十' = 10; '百' = 100; '千' = 1000; '万' = 10000 }
        foreach ($character in $kanji.ToCharArray()) {
            $character = [string]$character
            if ($units.ContainsKey($character)) {
                if ($character -eq '万') {
                    $section += $digits
                    if ($section -eq 0) { $section = [bigint]1 }
                    $total += $section * 10000
                    $section = [bigint]0
                } else {
                    if ($digits -eq 0) { $digits = [bigint]1 }
                    $section += $digits * $units[$character]
                }
                $digits = [bigint]0
            } else {
                $digit = '〇一二三四五六七八九'.IndexOf($character.Replace('零', '〇'))
                $literal += [string]$digit
                $digits = $digits * 10 + $digit
            }
        }
        if ($literal.Length -eq $kanji.Length) { return $literal }
        return ($total + $section + $digits).ToString([cultureinfo]::InvariantCulture)
    })

    # 連続英字や建物名を区切りにする。数字直後の単独Fは階数の区切りとして扱う。
    $number = ''
    $previousNumber = $false
    foreach ($match in [regex]::Matches($normalized, '[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+')) {
        $token = $match.Value
        $numeric = $token -cmatch '^[0-9]'
        if ($numeric -or ($token -cmatch '^[A-Z]$' -and -not ($token -ceq 'F' -and $previousNumber))) {
            $number += $token
        } elseif ($number -and -not $number.EndsWith('-')) {
            $number += '-'
        }
        $previousNumber = $numeric
    }
    $number = $number.TrimEnd('-') -creplace '(?<=[A-Z])-|-(?=[A-Z])', ''

    # 英字を2コードへ展開してから切り詰める。末尾が制御コード単体になる場合がある。
    $field = [regex]::Replace($number, '[A-Z]', {
        param($match)
        $offset = [int][char]$match.Value - 65
        [string]'abc'[[int][math]::Floor($offset / 10)] + [string]($offset % 10)
    })
    $field = $field.Substring(0, [math]::Min(13, $field.Length)).PadRight(13, 'd')
    $payload = $zip + $field
    $sum = 0
    foreach ($character in $payload.ToCharArray()) { $sum += $symbols.IndexOf($character) }
    return "<$payload$($symbols[(19 - $sum % 19) % 19])>"
}
