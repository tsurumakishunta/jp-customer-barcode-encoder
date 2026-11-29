<?php
// 組み込み時の注意
// 入力はUTF-8。intl の Normalizer が全角数字や互換文字をNFKCで正規化する。
// CSVは3列目の郵便番号をキーにし、7〜9列目を連結した町域までの住所を格納する。
// 町域を切った後の substr は、接頭辞の strlen と同じバイト単位を使用する。
// 住所の英字を展開するとASCIIだけが残るため、substr の13バイトは13コードに一致する。

declare(strict_types=1);

final class CustomerBarcode
{
    private const SYMBOLS = '0123456789-abcdefgh';
    private const DIGITS = ['〇'=>0,'零'=>0,'一'=>1,'二'=>2,'三'=>3,'四'=>4,'五'=>5,'六'=>6,'七'=>7,'八'=>8,'九'=>9];
    private const UNITS = ['十'=>10,'百'=>100,'千'=>1000,'万'=>10000];
    private ?array $towns = null;

    // CSVは住所全体を扱う場合だけ指定する。番地以降が別項目なら不要。
    public function __construct(?string $csvPath = null)
    {
        if ($csvPath === null) {
            return;
        }
        $this->towns = [];
        $file = new SplFileObject($csvPath, 'r');
        $file->setCsvControl(',', '"', '');
        while (!$file->eof()) {
            $row = $file->fgetcsv();
            if ($row === [null] || $row === false) {
                continue;
            }
            if (count($row) !== 15 || preg_match('/\A[0-9]{7}\z/', $row[2]) !== 1) {
                throw new InvalidArgumentException('郵便番号CSVの形式が不正です');
            }
            $town = self::normalize($row[8]);
            if (str_starts_with($town, '以下に掲載がない場合') || str_contains($town, '一円')) {
                continue;
            }
            $town = explode('(', $town, 2)[0];
            if ($town !== '') {
                $this->towns[$row[2]][] = self::normalize($row[6] . $row[7] . $town);
            }
        }
    }

    public function encode(?string $postalCode, ?string $address): string
    {
        $zip = preg_replace('/\A〒\s*/u', '', self::trim(self::normalize($postalCode ?? '')));
        if (preg_match('/\A[0-9]{3}-?[0-9]{4}\z/', $zip) !== 1 || str_ends_with($zip, '00')) {
            return '';
        }
        $zip = str_replace('-', '', $zip);
        $address = self::trim(self::normalize($address ?? ''));
        if ($this->towns !== null) {
            // 一致する町域のうち、最も長いものを採用する。
            $prefix = '';
            foreach ($this->towns[$zip] ?? [] as $town) {
                if (strlen($town) > strlen($prefix) && str_starts_with($address, $town)) {
                    $prefix = $town;
                }
            }
            if ($prefix === '') {
                return '';
            }
            $address = self::trim(substr($address, strlen($prefix)));
        }
        if ($address === '') {
            return '';
        }

        // 英字を2コードに展開してから、住所部分を13コードにそろえる。
        $field = preg_replace_callback('/[A-Z]/', static function (array $match): string {
            $offset = ord($match[0]) - ord('A');
            return 'abc'[intdiv($offset, 10)] . ($offset % 10);
        }, self::extract($address));
        $payload = $zip . str_pad(substr($field, 0, 13), 13, 'd');
        // CC4の埋め草も含めた総和を19の倍数にする。
        $sum = 0;
        foreach (str_split($payload) as $character) {
            $sum += strpos(self::SYMBOLS, $character);
        }
        return '<' . $payload . self::SYMBOLS[(19 - $sum % 19) % 19] . '>';
    }

    private static function normalize(string $value): string
    {
        return str_replace(['‐','‑','−'], '-', Normalizer::normalize($value, Normalizer::FORM_KC));
    }

    private static function trim(string $value): string
    {
        return preg_replace('/\A[\s\p{Z}]+|[\s\p{Z}]+\z/u', '', $value);
    }

    private static function extract(string $address): string
    {
        $address = str_replace(['&','/','・','.'], '', strtoupper($address));
        $address = preg_replace_callback('/[〇零一二三四五六七八九十百千万]+(?=丁目|丁|番地|番|号|地割|線|の|ノ)/u',
            static fn(array $match): string => self::kanjiNumber($match[0]), $address);
        preg_match_all('/[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+/u', $address, $matches);
        $result = '';
        $previousNumber = false;
        foreach ($matches[0] as $token) {
            $number = preg_match('/\A[0-9]/', $token) === 1;
            // 数字直後の単独Fは階数表記。後続データがあれば区切りを残す。
            if ($number || (preg_match('/\A[A-Z]\z/', $token) === 1 && !($token === 'F' && $previousNumber))) {
                $result .= $token;
            } elseif ($result !== '' && !str_ends_with($result, '-')) {
                $result .= '-';
            }
            $previousNumber = $number;
        }
        return preg_replace('/(?<=[A-Z])-|-(?=[A-Z])/', '', rtrim($result, '-'));
    }

    private static function kanjiNumber(string $value): string
    {
        if (!preg_match('/[十百千万]/u', $value)) {
            return strtr($value, array_map('strval', self::DIGITS));
        }
        $total = $section = $digits = 0;
        foreach (preg_split('//u', $value, -1, PREG_SPLIT_NO_EMPTY) as $character) {
            if ($character === '万') {
                $section += $digits;
                $total += ($section ?: 1) * self::UNITS[$character];
                $section = $digits = 0;
            } elseif (isset(self::UNITS[$character])) {
                $section += ($digits ?: 1) * self::UNITS[$character];
                $digits = 0;
            } else {
                $digits = $digits * 10 + self::DIGITS[$character];
            }
        }
        return (string) ($total + $section + $digits);
    }
}
