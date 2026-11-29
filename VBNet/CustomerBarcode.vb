' 組み込み時の注意
' 参照先は同梱のC#版をビルドしたクラスライブラリ。呼び出し側のルート名前空間との衝突を避けるため Global で参照する。
' CSVを指定すると住所全体に対応する。複数件を処理するときは同じインスタンスを使う。
' 不正入力や空欄に対する空文字の戻り値はC#版と同じ。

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
