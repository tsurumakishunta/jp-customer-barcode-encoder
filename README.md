# 郵便カスタマバーコード文字列の生成

郵便番号と住所から、日本郵便のカスタマバーコード用の印字文字列を生成します。戻り値は [JP Customer Barcodeフォント](https://github.com/tsurumakishunta/jp-customer-barcode-font) の文字割り当てに準拠しています。帳票では文字列全体にこのフォントを指定してください。

## 対応言語

| 言語 | ソース | 実行環境・依存関係 | 住所全体の入力 |
| --- | --- | --- | --- |
| C# | [CustomerBarcode.cs](CSharp/CustomerBarcode.cs) | .NET（.NET 10で検証）、標準の `TextFieldParser` | CSV指定時に対応 |
| PHP | [CustomerBarcode.php](PHP/CustomerBarcode.php) | PHP 8.1以降、`intl` 拡張 | CSV指定時に対応 |
| Ruby | [customer_barcode.rb](Ruby/customer_barcode.rb) | Ruby 3系、`csv` ライブラリ | CSV指定時に対応 |
| JavaScript | [customer-barcode.mjs](JavaScript/customer-barcode.mjs) | ブラウザ・Node.js向けESモジュール | 呼び出し側で町域名までを分割 |
| TypeScript | [customer-barcode.mts](TypeScript/customer-barcode.mts) | ES2020以降、外部モジュール不要 | 呼び出し側で町域名までを分割 |
| Python | [customer_barcode.py](Python/customer_barcode.py) | Python 3.9以降、標準ライブラリ | CSV指定時に対応 |
| PowerShell | [CustomerBarcode.ps1](PowerShell/CustomerBarcode.ps1) | PowerShell 7、標準.NET API | 呼び出し側で町域名までを分割 |
| VB.NET | [CustomerBarcode.vb](VBNet/CustomerBarcode.vb) | .NET、標準の `TextFieldParser` | CSV指定時に対応 |
| VBA | [CustomerBarcode.bas](VBA/CustomerBarcode.bas) | 日本語環境のWindows版Excel、VBA7、VBScript.RegExp | 呼び出し側で町域名までを分割 |
| F# | [CustomerBarcode.fsx](FSharp/CustomerBarcode.fsx) | .NET SDKのF# Interactive | 呼び出し側で町域名までを分割 |
| Perl | [CustomerBarcode.pm](Perl/CustomerBarcode.pm) | Perlの標準モジュール `Unicode::Normalize` と `Math::BigInt` | 呼び出し側で町域名までを分割 |
| R | [customer_barcode.R](R/customer_barcode.R) | Rと `stringi` | 呼び出し側で町域名までを分割 |
| Julia | [CustomerBarcode.jl](Julia/CustomerBarcode.jl) | Julia標準の `Unicode` | 呼び出し側で町域名までを分割 |
| Java | [CustomerBarcode.java](Java/CustomerBarcode.java) | JDK 11以降 | 呼び出し側で町域名までを分割 |
| Go | [customer_barcode.go](Go/customer_barcode.go) | Goと `golang.org/x/text/unicode/norm` | 呼び出し側で町域名までを分割 |
| Elixir | [customer_barcode.ex](Elixir/customer_barcode.ex) | Elixir標準ライブラリ | 呼び出し側で町域名までを分割 |
| Clojure | [customer_barcode.clj](Clojure/customer_barcode.clj) | ClojureとJVM標準API | 呼び出し側で町域名までを分割 |

各言語の変換処理はそれぞれのソース内で完結します。

## 実行確認

F#は.NET SDKのF# Interactiveで、標準例・全角入力・空欄と桁数・切り詰め境界を確認しています。Java・Go・Perl・R・Julia・Elixir・Clojureの追加ソースは、この環境での実行確認が未完了です。

## 使用例

どの言語も、郵便番号と住所の2引数から印字用文字列を返します。以下は町域名以降の住所を渡す例です。

### C#

`CSharp/CustomerBarcode.cs` をプロジェクトに追加します。住所全体を渡す場合は、初期化時に `new CustomerBarcode("utf_ken_all.csv")` とします。

```csharp
using JapanPost.Barcode;

var encoder = new CustomerBarcode();
string barcode = encoder.Encode("100-0013", "1丁目3番2号 郵便プラザ503室");
// barcode = "<10000131-3-2-503dddd9>"
```

### PHP

`PHP/CustomerBarcode.php` を呼び出し元と同じフォルダーに置きます。住所全体を渡す場合は `new CustomerBarcode('utf_ken_all.csv')` とします。

```php
<?php
require_once __DIR__ . '/CustomerBarcode.php';

$encoder = new CustomerBarcode();
$barcode = $encoder->encode('100-0013', '1丁目3番2号 郵便プラザ503室');
// $barcode = '<10000131-3-2-503dddd9>'
```

### Ruby

`Ruby/customer_barcode.rb` を呼び出し元と同じフォルダーに置きます。住所全体を渡す場合は `CustomerBarcode.new('utf_ken_all.csv')` とします。

```ruby
require_relative 'customer_barcode'

encoder = CustomerBarcode.new
barcode = encoder.encode('100-0013', '1丁目3番2号 郵便プラザ503室')
# barcode = '<10000131-3-2-503dddd9>'
```

### JavaScript

リポジトリのルートに置いたESモジュールから `JavaScript/customer-barcode.mjs` を読み込みます。ブラウザでは呼び出し元を `type="module"` で読み込みます。

```javascript
import { encodeCustomerBarcode } from "./JavaScript/customer-barcode.mjs";

const barcode = encodeCustomerBarcode("100-0013", "1丁目3番2号 郵便プラザ503室");
// barcode = "<10000131-3-2-503dddd9>"
```

### TypeScript

リポジトリのルートに置いた `.mts` から読み込みます。ES2020以降・`NodeNext` を対象にコンパイルしてください。例の `.mjs` は `customer-barcode.mts` のコンパイル後の拡張子です。

```typescript
import { encodeCustomerBarcode } from "./TypeScript/customer-barcode.mjs";

const barcode: string = encodeCustomerBarcode("100-0013", "1丁目3番2号 郵便プラザ503室");
// barcode = "<10000131-3-2-503dddd9>"
```

### Python

`Python/customer_barcode.py` を呼び出し元と同じフォルダーに置きます。住所全体を渡す場合は `CustomerBarcode("utf_ken_all.csv")` とします。

```python
from customer_barcode import CustomerBarcode

encoder = CustomerBarcode()
barcode = encoder.encode("100-0013", "1丁目3番2号 郵便プラザ503室")
# barcode = "<10000131-3-2-503dddd9>"
```

### PowerShell

リポジトリのルートからスクリプトをドットソースします。配布時は `CustomerBarcode.ps1` だけを配置できます。

```powershell
. ./PowerShell/CustomerBarcode.ps1

$barcode = ConvertTo-CustomerBarcode '100-0013' '1丁目3番2号 郵便プラザ503室'
# $barcode = '<10000131-3-2-503dddd9>'
```

### VB.NET

`VBNet/CustomerBarcode.vb` をVB.NETプロジェクトに追加します。住所全体を渡す場合はコンストラクターに `"utf_ken_all.csv"` を指定します。別プロジェクトから参照する場合は、設定されたルート名前空間も呼び出し名に含めます。

```vbnet
Dim encoder As New JapanPost.Barcode.VBNet.CustomerBarcode()
Dim barcode As String = encoder.Encode("100-0013", "1丁目3番2号 郵便プラザ503室")
' barcode = "<10000131-3-2-503dddd9>"
```

### VBA

日本語環境のWindows版Excelでブックを `.xlsm` として保存し、VBAエディターの **ファイル → ファイルのインポート** で `VBA/CustomerBarcode.bas` を取り込みます。ファイルはCP932です。VBA7の32/64ビット版を対象とし、Windowsの `Normaliz.dll` と `VBScript.RegExp` を使用します。

A2に郵便番号、B2に町域名以降の住所を入力し、C2に次の式を設定します。先頭ゼロを保持するため、A列は入力前に文字列形式にします。

```excel
=CustomerBarcode(A2,B2)
```

A2が `100-0013`、B2が `1丁目3番2号 郵便プラザ503室` の場合、C2の値は `<10000131-3-2-503dddd9>` です。C2のフォントをJP Customer Barcodeに指定すると、バーコードとして表示できます。

以下の使用例も、出力は `<10000131-3-2-503dddd9>` です。

### F#

FSharp/ に次の使用例を `example.fsx` として保存し、`dotnet fsi FSharp/example.fsx` を実行します。

```fsharp
#load "CustomerBarcode.fsx"
let barcode = CustomerBarcode.encode "100-0013" "1丁目3番2号 郵便プラザ503室"
printfn "%s" barcode
```

### Perl

Perl/ に次の使用例をUTF-8の `example.pl` として保存し、リポジトリのルートで `perl -I Perl Perl/example.pl` を実行します。ファイルから読んだ住所はあらかじめUTF-8からデコードしてください。

```perl
use utf8;
use CustomerBarcode qw(encode_customer_barcode);

my $barcode = encode_customer_barcode('100-0013', '1丁目3番2号 郵便プラザ503室');
print "$barcode\n";
```

### R

初回に `install.packages("stringi")` を実行し、次の使用例をリポジトリのルートから実行します。データフレームでは、郵便番号列を文字列にしてから行ごとに関数を適用します。

```r
source("R/customer_barcode.R", encoding = "UTF-8")
barcode <- customer_barcode("100-0013", "1丁目3番2号 郵便プラザ503室")
cat(barcode, "\n", sep = "")
```

### Julia

リポジトリのルートからJuliaを起動し、次の使用例を実行します。

```julia
include("Julia/CustomerBarcode.jl")
using .CustomerBarcode

barcode = encode_customer_barcode("100-0013", "1丁目3番2号 郵便プラザ503室")
println(barcode)
```

### Java

Java/ に次の使用例を `Example.java` として保存し、そのフォルダーで `javac -encoding UTF-8 CustomerBarcode.java Example.java`、続けて `java Example` を実行します。

```java
public class Example {
    public static void main(String[] args) {
        String barcode = CustomerBarcode.encode("100-0013", "1丁目3番2号 郵便プラザ503室");
        System.out.println(barcode);
    }
}
```

### Go

既存Goモジュール直下の `customerbarcode/` にソースを置き、`go get golang.org/x/text/unicode/norm` を実行します。次はモジュール名が `example.com/demo` の場合です。

```go
package main

import (
    "fmt"
    "example.com/demo/customerbarcode"
)

func main() {
    barcode := customerbarcode.Encode("100-0013", "1丁目3番2号 郵便プラザ503室")
    fmt.Println(barcode)
}
```

### Elixir

リポジトリのルートで `iex` を起動し、次の使用例を実行します。Mixプロジェクトではソースを `lib/` に置けます。

```elixir
Code.require_file("Elixir/customer_barcode.ex")
barcode = CustomerBarcode.encode("100-0013", "1丁目3番2号 郵便プラザ503室")
IO.puts(barcode)
```

### Clojure

リポジトリのルートでClojureのREPLを起動し、次の使用例を実行します。プロジェクトに組み込む場合はソースパスにファイルを置き、`customer-barcode` 名前空間を読み込みます。

```clojure
(load-file "Clojure/customer_barcode.clj")
(def barcode (customer-barcode/encode "100-0013" "1丁目3番2号 郵便プラザ503室"))
(println barcode)
```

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

## 追加候補16言語の実装設計

### 共通の入出力と処理順

1. 郵便番号と住所を文字列として受け取る。郵便番号の先頭ゼロを残す。
2. NFKCで正規化し、対応するハイフンを半角に統一する。〒や前後の空白を整理し、7桁の数字または3桁-4桁の形式を確認する。空欄・形式不正・末尾00は空文字とする。
3. 町域名以降を受け取る構成を基本にする。住所全体を扱う場合は日本郵便CSVを初期化時に読み込み、郵便番号が一致する町域のうち最長の先頭一致で分割する。条件付き町域は呼び出し元で確認する。
4. 算用数字と単独英字、区切りを抽出する。指定の語の直前の漢数字、数字直後の単独F、英字前後のハイフンはREADMEの個別規則に従う。
5. 英字を制御コードと数字に展開し、住所を13コードにする。切り詰め後に英字の制御コードだけが残る場合がある。不足分は `d` で補う。
6. 郵便番号と住所コードの計20コードを合計する。文字 `0123456789-abcdefgh` の位置（0始まり）を値とし、`(19 - 合計 % 19) % 19` を同じ文字表に戻す。
7. `<` ＋ 郵便番号 ＋ 住所13コード ＋ チェックデジット ＋ `>` を返す。帳票で [JP Customer Barcodeフォント](https://github.com/tsurumakishunta/jp-customer-barcode-font) を文字列全体に適用する。

### 照合例

| 入力 | 確認する結果 |
| --- | --- |
| `100-0013` ／ `1丁目3番2号 郵便プラザ503室` | `<10000131-3-2-503dddd9>` |
| `〒１００－００１３` ／ `一丁目三番二号 郵便プラザ５０３室` | 同じ文字列 |
| `1000013` ／ 空白のみ | 空文字 |
| `100000` ／ `1丁目3番2号` | 空文字 |
| `1000013` ／ `123456789012A` | 郵便番号直後の13コードが `123456789012a` |
| `1000013` ／ `6丁目7-14 ABCビル2F201号室` | 抽出結果が `6-7-14-2-201` |

### 言語別

#### Kotlin

- **用途**　Android・JVMバックエンド
- **実装方法**　Kotlinで変換規則を実装する。Androidでは処理をUIスレッドから分離し、住所CSVは必要な場合だけ読み込む。
- **依存関係と注意点**　JVM標準の `Normalizer` を共有できる。Kotlin Multiplatformの共通コードにする場合は各プラットフォームの正規化実装を用意する。
- **個別に確認する点**　nullable入力の扱い、Android実機のフォント描画、Java版との出力一致を確認する。

#### Scala

- **用途**　JVM業務処理・Spark
- **実装方法**　Scalaで変換関数を実装し、`Option` の欠損は空文字に変換する。Sparkでは変換関数をワーカー側で実行する。
- **依存関係と注意点**　JVM標準の正規化を利用。CSV索引を行ごとに構築しない。
- **個別に確認する点**　nullと空欄の扱い、分散実行での索引再利用、先頭ゼロを確認する。

#### Rust

- **用途**　CLI・ネイティブサービス
- **実装方法**　`encode(postal_code: &str, address: &str) -> String` を公開する。住所は `chars()`、展開済みの住所コードはASCIIとして扱う。
- **依存関係と注意点**　`unicode-normalization` と、CSV対応時は `csv` を利用する。英字前後のハイフンは文字走査で除去する。
- **個別に確認する点**　マルチバイト境界、長い入力、13コード目で制御コードだけが残る例を確認する。

#### C

- **用途**　既存のネイティブシステム・組み込み
- **実装方法**　UTF-8入力2つを受け取る変換関数を設計する。出力領域を呼び出し側で確保するC APIなら終端NULを含む24バイトが必要。
- **依存関係と注意点**　ICUなどのUnicode実装を使用。CSVは専用のパーサーを使用する。メモリ所有権とエラー返却方法をAPIで定義する。
- **個別に確認する点**　長大入力、バッファ長、UTF-8不正入力、nullポインターを確認する。

#### C++

- **用途**　ネイティブGUI・既存業務ソフト
- **実装方法**　UTF-8の `std::string_view` を2つ受け、`std::string` を返す。C版やICUを共有できる。
- **依存関係と注意点**　標準文字列だけでNFKCが完結しないため、ICU等を利用する。CSV索引の寿命は変換クラスのインスタンスに合わせる。
- **個別に確認する点**　WindowsのUTF-16との変換、長い入力、例外時の契約を確認する。

#### Swift

- **用途**　iOS・macOS
- **実装方法**　`encode(postalCode:address:)` を公開する。入力文字列を正規化し、バーコード用コード列を作った後で表示側に渡す。
- **依存関係と注意点**　Foundationの互換分解・合成に相当する正規化を使用。CSVは引用符を解釈できる読込処理を用意する。
- **個別に確認する点**　住所の切り分けで文字位置を誤らないこと、アプリ内フォント登録、実機での表示を確認する。

#### Objective-C

- **用途**　既存iOS・macOSアプリ
- **実装方法**　`NSString` を2つ受けるメソッドとして提供し、SwiftまたはC実装を呼び出す構成が可能。
- **依存関係と注意点**　Foundationで文字列を正規化する。ネイティブ版を呼び出す場合は文字コードとメモリ所有権を明示する。
- **個別に確認する点**　`nil` 入力、UTF-8変換、フォントのアプリ内登録を確認する。

#### Dart

- **用途**　Flutterのスマホ・Web・デスクトップ
- **実装方法**　`String encode(String? postalCode, String? address)` を公開する。住所はUnicode文字として走査し、結果をFlutterの指定フォントで描画する。
- **依存関係と注意点**　NFKC対応のライブラリが必要。Flutter Webも対象ならDart VMとWebの両方で正規化と整数計算を確認する。
- **個別に確認する点**　全角入力、Webと実機の出力一致、フォントアセットの同梱を確認する。

#### Power Query M

- **用途**　Excel・Power BIの取込時変換
- **実装方法**　列追加で郵便番号と住所を渡すカスタム関数にする。正規化用の対応表を用意するか、外部処理で変換済み列を渡す。
- **依存関係と注意点**　全UnicodeのNFKC同等処理を自前で再現するコストがある。CSV取込時は郵便番号列をテキスト型に指定する。
- **個別に確認する点**　更新時に先頭ゼロを維持すること、該当列がnullの場合、Excel上のフォント指定を確認する。

#### T-SQL

- **用途**　SQL Server・Azure SQL内の帳票準備
- **実装方法**　`nvarchar` の2引数を受ける関数やバッチ処理を作る。全角処理に対応表を使う場合は、その範囲を明記する。
- **依存関係と注意点**　照合順序の大文字小文字・全角半角同一視に注意。厳密に比較する箇所はバイナリ系照合を使う。大量処理は実行計画も確認する。
- **個別に確認する点**　`NULL`、先頭ゼロ、照合順序、数万件規模での処理時間を確認する。

#### PL/pgSQL

- **用途**　PostgreSQLでの一括生成
- **実装方法**　2つの `text` を受け取る関数を作る。郵便番号マスターを使う場合は別テーブルで管理し、郵便番号で絞ってから町域を照合する。
- **依存関係と注意点**　UTF-8データベースでNFKC正規化と正規表現を使う。利用する正規化関数の可用性をDBのバージョンで確認する。
- **個別に確認する点**　照合順序、空文字とNULL、町域索引の有無、実行計画を確認する。

#### PL/SQL

- **用途**　Oracle Database内の帳票処理
- **実装方法**　住所の抽出とチェックデジットを関数にまとめ、必要ならCSVを町域テーブルに取り込む。
- **依存関係と注意点**　Oracleでは長さゼロの文字列がNULL扱いになるため、空欄の呼び出し契約をDB側とアプリ側で合わせる。正規化の対応範囲も取り決める。
- **個別に確認する点**　NULL返却、文字長とバイト長、DB文字セット、件数増加時の処理時間を確認する。

#### Lua

- **用途**　組み込み機器・拡張スクリプト
- **実装方法**　フォント向け文字列を返すモジュールにする。UTF-8入力を扱う場合はコードポイント単位で住所を走査する。
- **依存関係と注意点**　UTF-8走査機能に加えNFKCを提供するライブラリかホスト側の正規化が必要。CSVの全件ロードは機器メモリに合わせて判断する。
- **個別に確認する点**　ランタイム間のライブラリ差、メモリ使用量、全角入力を確認する。

#### Erlang

- **用途**　BEAMの既存サービス
- **実装方法**　UTF-8バイナリを受けてASCIIバイナリを返す。Elixirと同じBEAM向けの核を共有できる。
- **依存関係と注意点**　OTPのUnicode変換と正規表現を使用する。文字リストとUTF-8バイナリの扱いを明示する。
- **個別に確認する点**　バイナリの切り詰め位置、異常なエンコーディング、Elixir版との一致を確認する。

#### Delphi

- **用途**　Windows業務アプリ・帳票
- **実装方法**　`UnicodeString` の2引数を持つ関数にする。帳票のテキスト要素に戻り値を指定する。
- **依存関係と注意点**　Windows APIやUnicodeライブラリでNFKCを実施。CSVはUTF-8で開き、引用符付きフィールドを解釈する。
- **個別に確認する点**　Win32／Win64でのAPI宣言、帳票のフォント埋め込み、先頭ゼロを確認する。

#### Pascal

- **用途**　Free PascalやLazarusの既存アプリ
- **実装方法**　UTF-8を前提とする関数またはクラスを作る。Delphi互換にする場合はUnicode文字列の型と変換動作をそろえる。
- **依存関係と注意点**　利用するOSとコンパイラに応じてICU等の正規化手段を用意する。
- **個別に確認する点**　Windows/Linux間の出力一致、UTF-8文字走査、文字列型の設定を確認する。

## 日本郵便の参照資料

- [生成の概要（p17）](https://www.post.japanpost.jp/service/search/zipcode/zipmanual/p17.html)
- [住所Aと住所Bの分割（p18）](https://www.post.japanpost.jp/service/search/zipcode/zipmanual/p18.html)
- [文字情報の抽出（p19）](https://www.post.japanpost.jp/service/search/zipcode/zipmanual/p19.html)
- [切り捨てと補完（p20）](https://www.post.japanpost.jp/service/search/zipcode/zipmanual/p20.html)
- [チェックデジット（p21）](https://www.post.japanpost.jp/service/search/zipcode/zipmanual/p21.html)
