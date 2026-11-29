# 郵便カスタマバーコード文字列の生成

郵便番号と住所から、日本郵便のカスタマバーコード用の印字文字列を生成します。戻り値は [JP Customer Barcodeフォント](https://github.com/tsurumakishunta/jp-customer-barcode-font) の文字割り当てに準拠しています。帳票では文字列全体にこのフォントを指定してください。

| 言語 | 組み込むファイル | 実行環境 |
| --- | --- | --- |
| C# | [CustomerBarcode.cs](CSharp/CustomerBarcode.cs) | .NET（.NET 10で検証）、標準の `TextFieldParser` を使用 |
| PHP | [CustomerBarcode.php](PHP/CustomerBarcode.php) | PHP 8.1以降、`intl` 拡張 |
| Ruby | [customer_barcode.rb](Ruby/customer_barcode.rb) | Ruby 3系、`csv` ライブラリ |

## 使用例

### C#

```csharp
using JapanPost.Barcode;

var encoder = new CustomerBarcode();
string barcode = encoder.Encode("100-0013", "1丁目3番2号 郵便プラザ503室");
// <10000131-3-2-503dddd9>

// 都道府県から始まる住所全体を入力する場合
var fullAddressEncoder = new CustomerBarcode("utf_ken_all.csv");
string same = fullAddressEncoder.Encode(
    "100-0013", "東京都千代田区霞が関1丁目3番2号 郵便プラザ503室");
```

### PHP

```php
require_once __DIR__ . '/CustomerBarcode.php';

$encoder = new CustomerBarcode();
echo $encoder->encode('100-0013', '1丁目3番2号 郵便プラザ503室');
// <10000131-3-2-503dddd9>
```

### Ruby

```ruby
require_relative 'customer_barcode'

encoder = CustomerBarcode.new
puts encoder.encode('100-0013', '1丁目3番2号 郵便プラザ503室')
# <10000131-3-2-503dddd9>
```

PHP・Rubyでも、生成時の引数は郵便番号と住所の2つです。住所全体を入力する場合は、インスタンス生成時に `utf_ken_all.csv` を渡します。

## 入力と戻り値

- 郵便番号は文字列で渡してください。先頭のゼロを保持します。全角英数字等をNFKCで正規化し、先頭の〒と郵便番号の区切りハイフンを取り除きます。区切りは3桁目の後だけ許容します。
- 郵便番号が7桁の数字に正規化できない場合、郵便番号の末尾が `00` の場合、または住所が空欄（null・空文字・空白のみ）の場合は空文字列を返します。
- CSVを指定しない場合、住所には町域名以降の住所（番地・建物名・部屋番号など）を渡してください。
- CSVを指定する場合は、日本郵便の [UTF-8版郵便番号データ](https://www.post.japanpost.jp/service/search/zipcode/download/utf-zip.html) を解凍して指定します。都道府県・市区町村・町域名の最長一致で住所を分割します。該当する町域が見つからない場合や、分割後に住所が空欄の場合は空文字列を返します。CSVの欠落・形式不正は初期化エラーになります。
- 住所全体モードは、町域名の別表記や、丁目・番地・階数などで郵便番号が変わる条件まで照合する機能を持ちません。郵便番号と町域の境界を確認済みのデータでは、町域名以降を渡すモードを使ってください。個別郵便番号や私書箱・受取人払の専用処理は対象外です。

## 変換仕様

1. 町域名以降から算用数字、ハイフン、単独の英字を抽出します。英字は大文字化し、`&`・`/`・`・`・`.` は詰め、漢字・かな・空白や連続した英字などは区切りとして扱います。
2. 指定の語（丁目、丁、番地、番、号、地割、線、の、ノ）の直前にある漢数字は算用数字に変換します。数字直後の単独の `F` は階の表記として除き、後続の抽出データがあれば区切りを残します。
3. 重複や端の区切りを整理し、単独英字の前後のハイフンを除きます。この処理で隣り合った英字は残します。
4. 英字を2コードに展開します。A〜JはCC1＋0〜9、K〜TはCC2＋0〜9、U〜ZはCC3＋0〜5です。展開後に住所表示番号を13コードで切り、英字の制御コードだけが13コード目に来た場合はそのまま残します。不足分はCC4で末尾に補完します。
5. 郵便番号7桁と住所13コードを合計し、チェックデジットを加えた総和が19の倍数となるようにします。値は数字が0〜9、ハイフンが10、CC1〜CC8が11〜18です。
6. スタートとストップを付け、合計23文字を返します。フォントでは67本のバーとして描画されます。

| 仕様上のコード | このフォント向けの出力 |
| --- | --- |
| 開始／終了 | `<` ／ `>` |
| 数字／ハイフン | `0`〜`9` ／ `-` |
| CC1〜CC8 | `a`〜`h` |
| CC4の補完 | `d` |

例の末尾の `9` はチェックデジット、その次の `>` はストップです。大文字・小文字を区別してそのまま印字してください。

## 追加言語の組み込み

| 言語 | ファイル | 住所入力 |
| --- | --- | --- |
| JavaScript | [customer-barcode.mjs](JavaScript/customer-barcode.mjs) | 町域名以降。ブラウザ・Node.js向けのESモジュール |
| TypeScript | [customer-barcode.mts](TypeScript/customer-barcode.mts) | 町域名以降。JavaScript版を共有。ES2020以降を対象にし、`JavaScript/` も配置 |
| Python | [customer_barcode.py](Python/customer_barcode.py) | 町域名以降、またはCSV指定で住所全体。Python 3.9以降、標準ライブラリのみ |
| PowerShell | [CustomerBarcode.ps1](PowerShell/CustomerBarcode.ps1) | 町域名以降。PowerShell 7向け。同梱の `CSharp/` を相対位置に配置 |
| VB.NET | [CustomerBarcode.vb](VBNet/CustomerBarcode.vb) | 町域名以降、またはCSV指定で住所全体。C#版を含む.NETクラスライブラリへの参照が必要 |

すべて郵便番号と住所の2引数で呼び出します。戻り値はフォントで印字する文字列です。

```javascript
import { encodeCustomerBarcode } from "./JavaScript/customer-barcode.mjs";
const barcode = encodeCustomerBarcode("100-0013", "1丁目3番2号 郵便プラザ503室");
```

TypeScriptでは、`JavaScript/customer-barcode.d.mts` を含めて配置し、`TypeScript/customer-barcode.mts` が公開する同名の関数を利用できます。

```python
from customer_barcode import CustomerBarcode

encoder = CustomerBarcode()  # 住所全体を渡す場合は utf_ken_all.csv を指定
barcode = encoder.encode("100-0013", "1丁目3番2号 郵便プラザ503室")
```

```powershell
. ./PowerShell/CustomerBarcode.ps1
ConvertTo-CustomerBarcode '100-0013' '1丁目3番2号 郵便プラザ503室'
```

```vbnet
Dim encoder As New JapanPost.Barcode.VBNet.CustomerBarcode()
Dim barcode As String = encoder.Encode("100-0013", "1丁目3番2号 郵便プラザ503室")
```

## 追加候補と主な用途

| 候補 | 用途 |
| --- | --- |
| Java / Kotlin / Scala | JVMの業務システム、Android |
| Go / Rust / C / C++ | CLI、サーバー処理、ネイティブアプリ |
| Swift / Objective-C | iOS、macOS |
| Dart | Flutterアプリ |
| F# / Power Query M / VBA | .NET、Excelでのデータ整形・帳票 |
| T-SQL / PostgreSQL PL/pgSQL / Oracle PL/SQL | DB内での一括生成 |
| Perl / Lua / R / Julia | バッチ処理、組み込み、データ処理 |
| Elixir / Erlang / Clojure | 各ランタイムのサーバー処理 |
| Delphi / Pascal | Windowsの既存業務アプリ |

生成処理自体はフォントを必要とせず、印字側でTrueTypeフォントを指定します。既存の変換と同じ結果にするには、Unicode正規化、住所抽出、制御コード展開、モジュラス19の計算をそろえる必要があります。

## 日本郵便の参照資料

- [生成の概要（p17）](https://www.post.japanpost.jp/service/search/zipcode/zipmanual/p17.html)
- [住所Aと住所Bの分割（p18）](https://www.post.japanpost.jp/service/search/zipcode/zipmanual/p18.html)
- [文字情報の抽出（p19）](https://www.post.japanpost.jp/service/search/zipcode/zipmanual/p19.html)
- [切り捨てと補完（p20）](https://www.post.japanpost.jp/service/search/zipcode/zipmanual/p20.html)
- [チェックデジット（p21）](https://www.post.japanpost.jp/service/search/zipcode/zipmanual/p21.html)
