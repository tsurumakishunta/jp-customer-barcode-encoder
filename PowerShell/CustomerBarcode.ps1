function ConvertTo-CustomerBarcode {
    <#
    .SYNOPSIS
        JP Customer Barcodeフォント向けの印字文字列を返します。
    .DESCRIPTION
        住所には町域名以降を渡します。正式な住所の切り分けは呼び出し側で行います。
        同梱のC#実装をメモリ内で読み込み、C#版と同じ変換を行います。
    #>
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)][AllowEmptyString()][string]$PostalCode,
        [Parameter(Position = 1)][AllowEmptyString()][string]$Address
    )

    if (-not ('JapanPost.Barcode.CustomerBarcode' -as [type])) {
        # PowerShell 7の.NET環境で、CSV読み込みに必要な標準アセンブリも参照する。
        $sourcePath = Join-Path $PSScriptRoot '../CSharp/CustomerBarcode.cs'
        Add-Type -Path $sourcePath -ReferencedAssemblies @(
            'System.Runtime', 'System.Collections', 'System.Text.RegularExpressions',
            'System.Text.Encoding.Extensions', 'Microsoft.VisualBasic.Core'
        ) -ErrorAction Stop
    }
    [JapanPost.Barcode.CustomerBarcode]::EncodeAddressPart($PostalCode, $Address)
}
