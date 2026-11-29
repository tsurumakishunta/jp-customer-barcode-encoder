Attribute VB_Name = "CustomerBarcodeModule"
Option Explicit

' WindowsのNFKC正規化を利用する。VBA7の32/64ビット版に対応。
Private Declare PtrSafe Function NormalizeString Lib "Normaliz.dll" ( _
    ByVal form As Long, ByVal source As LongPtr, ByVal sourceLength As Long, _
    ByVal target As LongPtr, ByVal targetLength As Long) As Long
Private Const Symbols As String = "0123456789-abcdefgh"
Private Const Kanji As String = "〇一二三四五六七八九"
Private Const Units As String = "十百千万"

' ワークシートから =CustomerBarcode(A2,B2) で呼び出す。
' 住所は町域名以降。郵便番号の先頭ゼロを残すにはセルを文字列にする。
Public Function CustomerBarcode(ByVal postalCode As Variant, ByVal address As Variant) As String
    If IsError(postalCode) Or IsError(address) Or IsNull(postalCode) Or IsNull(address) Then Exit Function
    Dim zip As String, value As String, rx As Object
    zip = Clean(CStr(postalCode))
    value = Clean(CStr(address))
    Set rx = Regex("^\s+|\s+$")
    zip = rx.Replace(zip, "")
    value = rx.Replace(value, "")
    If value = "" Then Exit Function
    zip = Regex("^〒\s*").Replace(zip, "")
    If Not Regex("^[0-9]{3}-?[0-9]{4}$").Test(zip) Or Right$(zip, 2) = "00" Then Exit Function
    zip = Replace(zip, "-", "")

    ' 数字・単独英字を抽出してから、英字を制御コードと数字の2コードへ展開する。
    Dim number As String, field As String, ch As String, i As Long, offset As Long
    number = ExtractNumber(value)
    For i = 1 To Len(number)
        ch = Mid$(number, i, 1)
        If IsLetter(ch) Then
            offset = AscW(ch) - AscW("A")
            field = field & Mid$("abc", 1 + offset \ 10, 1) & CStr(offset Mod 10)
        Else
            field = field & ch
        End If
        If Len(field) >= 13 Then Exit For
    Next i

    ' 住所が13コードに満たない分はCC4 (d)。切り詰め位置で制御コードだけが残る場合もある。
    Dim payload As String, total As Long
    payload = zip & Left$(field & String$(13, "d"), 13)
    For i = 1 To Len(payload)
        total = total + InStr(1, Symbols, Mid$(payload, i, 1), vbBinaryCompare) - 1
    Next i
    CustomerBarcode = "<" & payload & Mid$(Symbols, 1 + ((19 - total Mod 19) Mod 19), 1) & ">"
End Function

Private Function Clean(ByVal value As String) As String
    If Len(value) = 0 Then Exit Function
    Dim length As Long, buffer As String
    ' 最初の呼び出しで必要なバッファ長を取得し、返却された文字数だけを使う。
    length = NormalizeString(5, StrPtr(value), Len(value), 0, 0)
    If length <= 0 Then Exit Function
    buffer = String$(length, vbNullChar)
    length = NormalizeString(5, StrPtr(value), Len(value), StrPtr(buffer), Len(buffer))
    If length <= 0 Then Exit Function
    Clean = Replace(Replace(Replace(Left$(buffer, length), ChrW$(&H2010), "-"), ChrW$(&H2011), "-"), ChrW$(&H2212), "-")
End Function

Private Function Regex(ByVal pattern As String) As Object
    Set Regex = CreateObject("VBScript.RegExp")
    Regex.Pattern = pattern
    Regex.Global = True
End Function

Private Function IsLetter(ByVal value As String) As Boolean
    If Len(value) <> 1 Then Exit Function
    IsLetter = AscW(value) >= 65 And AscW(value) <= 90
End Function

Private Function ExtractNumber(ByVal value As String) As String
    value = Regex("[&/・.]").Replace(UCase$(value), "")
    Dim matches As Object, item As Object, i As Long
    Set matches = Regex("[〇零一二三四五六七八九十百千万]+(?=丁目|丁|番地|番|号|地割|線|の|ノ)").Execute(value)
    ' 後ろから置換すれば、まだ処理していない漢数字の開始位置が変わらない。
    For i = matches.Count - 1 To 0 Step -1
        Set item = matches.Item(i)
        value = Left$(value, item.FirstIndex) & KanjiNumber(item.Value) & Mid$(value, item.FirstIndex + item.Length + 1)
    Next i

    Dim result As String, token As String, numeric As Boolean, previousNumber As Boolean
    For Each item In Regex("[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+").Execute(value)
        token = item.Value
        numeric = Left$(token, 1) Like "#"
        ' 数字に続く単独Fは階数表記なので区切りとして扱う。
        If numeric Or (IsLetter(token) And Not (token = "F" And previousNumber)) Then
            result = result & token
        ElseIf Len(result) > 0 And Right$(result, 1) <> "-" Then
            result = result & "-"
        End If
        previousNumber = numeric
    Next item
    If Right$(result, 1) = "-" Then result = Left$(result, Len(result) - 1)

    ' VBScript.RegExpには後読みがないので、英字前後のハイフンは隣接文字を調べる。
    For i = 1 To Len(result)
        token = Mid$(result, i, 1)
        If token <> "-" Then
            ExtractNumber = ExtractNumber & token
        ElseIf Not IsLetter(Mid$(result, i - 1, 1)) And Not IsLetter(Mid$(result, i + 1, 1)) Then
            ExtractNumber = ExtractNumber & token
        End If
    Next i
End Function

Private Function KanjiNumber(ByVal value As String) As String
    If Not Regex("[十百千万]").Test(value) Then
        Dim pos As Long, c As String
        For pos = 1 To Len(value)
            c = Replace(Mid$(value, pos, 1), "零", "〇")
            KanjiNumber = KanjiNumber & CStr(InStr(1, Kanji, c, vbBinaryCompare) - 1)
        Next pos
        Exit Function
    End If

    ' 通常の番地より広い範囲をDecimalで処理する。範囲外の漢数字は抽出しない。
    On Error GoTo TooLarge
    Dim total As Variant, section As Variant, digits As Variant, unit As Long, i As Long, ch As String
    total = CDec(0): section = CDec(0): digits = CDec(0)
    For i = 1 To Len(value)
        ch = Mid$(value, i, 1)
        unit = InStr(1, Units, ch, vbBinaryCompare)
        Select Case unit
            Case 0
                digits = digits * 10 + InStr(1, Kanji, Replace(ch, "零", "〇"), vbBinaryCompare) - 1
            Case 4
                section = section + digits
                If section = 0 Then section = CDec(1)
                total = total + section * 10000
                section = CDec(0): digits = CDec(0)
            Case Else
                If digits = 0 Then digits = CDec(1)
                section = section + digits * Choose(unit, 10, 100, 1000)
                digits = CDec(0)
        End Select
    Next i
    KanjiNumber = CStr(total + section + digits)
    Exit Function
TooLarge:
    KanjiNumber = value
End Function
