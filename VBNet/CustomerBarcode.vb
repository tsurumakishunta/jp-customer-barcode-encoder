Option Strict On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Numerics
Imports System.Text
Imports System.Text.RegularExpressions
Imports Microsoft.VisualBasic.FileIO

Namespace JapanPost.Barcode.VBNet
    Public NotInheritable Class CustomerBarcode
        Private Const Symbols As String = "0123456789-abcdefgh"
        Private Const KanjiDigits As String = "〇一二三四五六七八九"
        Private ReadOnly towns As Dictionary(Of String, List(Of String))

        ' CSVの指定がある場合だけ住所全体を扱う。郵便番号は先頭ゼロを含む文字列で保持する。
        Public Sub New(Optional csvPath As String = Nothing)
            If csvPath Is Nothing Then Return
            towns = New Dictionary(Of String, List(Of String))(StringComparer.Ordinal)
            Using parser As New TextFieldParser(csvPath, Encoding.UTF8)
                parser.SetDelimiters(",")
                While Not parser.EndOfData
                    Dim row = parser.ReadFields()
                    If row Is Nothing OrElse row.Length <> 15 OrElse Not Regex.IsMatch(row(2), "\A[0-9]{7}\z") Then
                        Throw New FormatException("日本郵便のUTF-8版郵便番号CSVを指定してください。")
                    End If
                    Dim town = Normalize(row(8))
                    If town.StartsWith("以下に掲載がない場合", StringComparison.Ordinal) OrElse town.Contains("一円") Then Continue While
                    ' 括弧内の適用条件は住所Bの一部。郵便番号との適合性は呼び出し側で確認する。
                    town = town.Split("("c)(0)
                    If town.Length = 0 Then Continue While
                    Dim prefixes As List(Of String) = Nothing
                    If Not towns.TryGetValue(row(2), prefixes) Then
                        prefixes = New List(Of String)()
                        towns.Add(row(2), prefixes)
                    End If
                    prefixes.Add(Normalize(row(6) & row(7) & town).Trim())
                End While
            End Using
        End Sub

        Public Function Encode(postalCode As String, address As String) As String
            Dim zip = Regex.Replace(Normalize(If(postalCode, "")).Trim(), "\A〒\s*", "")
            If Not Regex.IsMatch(zip, "\A[0-9]{3}-?[0-9]{4}\z") OrElse zip.EndsWith("00", StringComparison.Ordinal) Then Return ""
            zip = zip.Replace("-", "")
            address = Normalize(If(address, "")).Trim()
            If towns IsNot Nothing Then
                Dim prefixes As List(Of String) = Nothing
                If Not towns.TryGetValue(zip, prefixes) Then Return ""
                ' 小さい町域名で早まって分割しないよう最長一致を採用する。
                Dim length = 0
                For Each prefix In prefixes
                    If prefix.Length > length AndAlso address.StartsWith(prefix, StringComparison.Ordinal) Then length = prefix.Length
                Next
                If length = 0 Then Return ""
                address = address.Substring(length).Trim()
            End If
            If address.Length = 0 Then Return ""

            Dim field As New StringBuilder()
            For Each ch In Extract(address)
                If ch >= "A"c AndAlso ch <= "Z"c Then
                    Dim offset = AscW(ch) - AscW("A"c)
                    field.Append("abc"(offset \ 10))
                    field.Append("0123456789"(offset Mod 10))
                Else
                    field.Append(ch)
                End If
                If field.Length >= 13 Then Exit For
            Next
            ' 13コード目が英字制御コードの場合、後続の数字だけを捨てる。
            If field.Length > 13 Then field.Length = 13
            Dim payload = zip & field.ToString().PadRight(13, "d"c)
            Dim sum = 0
            ' 郵便番号と住所の全20コードを合計する。開始・終了は含めない。
            For Each ch In payload
                sum += Symbols.IndexOf(ch)
            Next
            Return "<" & payload & Symbols((19 - sum Mod 19) Mod 19) & ">"
        End Function

        Private Shared Function Normalize(value As String) As String
            Return value.Normalize(NormalizationForm.FormKC).Replace("‐"c, "-"c).Replace("‑"c, "-"c).Replace("−"c, "-"c)
        End Function

        Private Shared Function Extract(address As String) As String
            ' A&Bは区切りを挿入せずABにする。漢数字は指定語の直前だけ算用数字にする。
            Dim value = Regex.Replace(address.ToUpperInvariant(), "[&/・.]", "")
            value = Regex.Replace(value, "[〇零一二三四五六七八九十百千万]+(?=丁目|丁|番地|番|号|地割|線|の|ノ)",
                                  Function(m) KanjiNumber(m.Value))
            Dim result As New StringBuilder()
            Dim previousNumber = False
            For Each token As Match In Regex.Matches(value, "[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+")
                Dim number = token.Value(0) >= "0"c AndAlso token.Value(0) <= "9"c
                Dim singleLetter = Regex.IsMatch(token.Value, "\A[A-Z]\z")
                ' 数字直後の単独Fは階数を表すため、後続データ用の区切りとして扱う。
                If number OrElse (singleLetter AndAlso Not (token.Value = "F" AndAlso previousNumber)) Then
                    result.Append(token.Value)
                ElseIf result.Length <> 0 AndAlso result(result.Length - 1) <> "-"c Then
                    result.Append("-"c)
                End If
                previousNumber = number
            Next
            Return Regex.Replace(result.ToString().TrimEnd("-"c), "(?<=[A-Z])-|-(?=[A-Z])", "")
        End Function

        Private Shared Function KanjiNumber(value As String) As String
            Dim total As BigInteger = 0, section As BigInteger = 0, digits As BigInteger = 0
            Dim literal As New StringBuilder()
            For Each ch In value
                Dim unit = "十百千万".IndexOf(ch)
                If unit < 0 Then
                    Dim digit = If(ch = "零"c, 0, KanjiDigits.IndexOf(ch))
                    digits = digits * 10 + digit
                    literal.Append("0123456789"(digit))
                Else
                    If unit = 3 Then
                        section += digits
                        total += If(section.IsZero, BigInteger.One, section) * 10000
                        section = 0
                    Else
                        section += If(digits.IsZero, BigInteger.One, digits) * {10, 100, 1000}(unit)
                    End If
                    digits = 0
                End If
            Next
            If literal.Length = value.Length Then Return literal.ToString()
            Return (total + section + digits).ToString(CultureInfo.InvariantCulture)
        End Function
    End Class
End Namespace
