module CustomerBarcode

using Unicode
export encode_customer_barcode

const SYMBOLS = "0123456789-abcdefgh"
const DIGITS = collect("〇一二三四五六七八九")
normalize(x::Nothing) = ""
normalize(x::AbstractString) = strip(replace(Unicode.normalize(x, :NFKC), r"[‐‑−]" => "-"))

function kanji_number(text)
    units = Dict('十' => 10, '百' => 100, '千' => 1000, '万' => 10000)
    total = section = digits = big(0)
    literal = IOBuffer()
    for ch in text
        if ch == '万'
            section += digits
            total += (iszero(section) ? 1 : section) * 10000
            section = digits = big(0)
        elseif haskey(units, ch)
            section += (iszero(digits) ? 1 : digits) * units[ch]
            digits = big(0)
        else
            digit = ch == '零' ? 0 : findfirst(==(ch), DIGITS) - 1
            digits = digits * 10 + digit
            print(literal, digit)
        end
    end
    # 連続した漢数字だけのときは先頭ゼロを保持する。
    occursin(r"[十百千万]", text) ? string(total + section + digits) : String(take!(literal))
end

"""郵便番号と町域名以降の住所を印字用文字列に変換する。"""
function encode_customer_barcode(postal_code, address)
    zip = replace(normalize(postal_code), r"\A〒\s*" => "")
    text = normalize(address)
    if !occursin(r"\A[0-9]{3}-?[0-9]{4}\z", zip) || endswith(zip, "00") || isempty(text)
        return ""
    end
    text = replace(uppercase(text), r"[&/・.]" => "")
    text = replace(text, r"[〇零一二三四五六七八九十百千万]+(?=丁目|丁|番地|番|号|地割|線|の|ノ)" => kanji_number)
    number = IOBuffer()
    previous_number = false
    last_hyphen = false
    for m in eachmatch(r"[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+", text)
        token = m.match
        numeric = '0' <= first(token) <= '9'
        letter = length(token) == 1 && 'A' <= first(token) <= 'Z'
        if numeric || (letter && !(token == "F" && previous_number))
            print(number, token)
            last_hyphen = false
        elseif position(number) > 0 && !last_hyphen
            print(number, '-')
            last_hyphen = true
        end
        previous_number = numeric
    end
    extracted = replace(String(take!(number)), r"-$" => "")
    extracted = replace(extracted, r"(?<=[A-Z])-|-(?=[A-Z])" => "")
    expanded = replace(extracted, r"[A-Z]" => function (letter)
        offset = Int(first(letter)) - Int('A')
        string("abc"[div(offset, 10) + 1], rem(offset, 10))
    end)
    # ここから先はASCII。13コードにそろえてモジュラス19を計算する。
    field = rpad(first(expanded, min(13, length(expanded))), 13, 'd')
    payload = replace(zip, "-" => "") * field
    total = sum(findfirst(==(c), SYMBOLS) - 1 for c in payload)
    "<" * payload * string(SYMBOLS[mod(-total, 19) + 1]) * ">"
end

end
