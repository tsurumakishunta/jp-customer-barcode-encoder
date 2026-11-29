Option Strict On

Namespace JapanPost.Barcode.VBNet
    Public NotInheritable Class CustomerBarcode
        Private ReadOnly encoder As Global.JapanPost.Barcode.CustomerBarcode

        ' CSV未指定なら町域名以降、指定時は都道府県から始まる住所全体を扱う。
        Public Sub New(Optional csvPath As String = Nothing)
            encoder = If(csvPath Is Nothing,
                         New Global.JapanPost.Barcode.CustomerBarcode(),
                         New Global.JapanPost.Barcode.CustomerBarcode(csvPath))
        End Sub

        ' C#版を参照し、住所抽出とチェックデジット計算を共有する。
        Public Function Encode(postalCode As String, address As String) As String
            Return encoder.Encode(postalCode, address)
        End Function
    End Class
End Namespace
