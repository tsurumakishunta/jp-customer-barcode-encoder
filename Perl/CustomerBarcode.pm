package CustomerBarcode;

use strict;
use warnings;
use utf8;
use Unicode::Normalize qw(NFKC);
use Math::BigInt;
use Exporter 'import';
our @EXPORT_OK = qw(encode_customer_barcode);

my $symbols = '0123456789-abcdefgh';

sub normalize {
    my $value = NFKC($_[0] // '');
    $value =~ tr/‐‑−/---/;
    $value =~ s/\A\s+|\s+\z//g;
    return $value;
}

sub kanji_number {
    my ($value) = @_;
    # 単位を伴わない漢数字は先頭ゼロを保持する。
    if ($value !~ /[十百千万]/) {
        $value =~ tr/〇零一二三四五六七八九/00123456789/;
        return $value;
    }
    my %units = (十 => 10, 百 => 100, 千 => 1000);
    my ($total, $section, $digits) = map { Math::BigInt->new(0) } 1..3;
    for my $ch (split //, $value) {
        if ($ch eq '万') {
            $section->badd($digits);
            $section->bone if $section->is_zero;
            $total->badd($section->bmul(10000));
            $section->bzero;
            $digits->bzero;
        } elsif (exists $units{$ch}) {
            $digits->bone if $digits->is_zero;
            $section->badd($digits->bmul($units{$ch}));
            $digits->bzero;
        } else {
            $digits->bmul(10)->badd(index('〇一二三四五六七八九', $ch eq '零' ? '〇' : $ch));
        }
    }
    return "$total" if $section->is_zero && $digits->is_zero;
    return $total->badd($section)->badd($digits)->bstr;
}

sub encode_customer_barcode {
    my ($postal_code, $address) = map { normalize($_) } @_;
    $postal_code =~ s/\A〒\s*//;
    return '' if $postal_code !~ /\A[0-9]{3}-?[0-9]{4}\z/ || $postal_code =~ /00\z/ || $address eq '';
    $postal_code =~ s/-//;

    # 入力はデコード済みUnicode文字列。住所には町域名以降を渡す。
    $address = uc $address;
    $address =~ s{[&/・.]}{}g;
    $address =~ s/([〇零一二三四五六七八九十百千万]+)(?=丁目|丁|番地|番|号|地割|線|の|ノ)/kanji_number($1)/ge;
    my ($number, $previous_number) = ('', 0);
    while ($address =~ /([A-Z]+|[0-9]+|-+|[^A-Z0-9-]+)/g) {
        my $token = $1;
        my $numeric = $token =~ /\A[0-9]/;
        if ($numeric || ($token =~ /\A[A-Z]\z/ && !($token eq 'F' && $previous_number))) {
            $number .= $token;
        } elsif (length($number) && $number !~ /-\z/) {
            $number .= '-';
        }
        $previous_number = $numeric;
    }
    $number =~ s/-\z//;
    $number =~ s/(?<=[A-Z])-|-(?=[A-Z])//g;
    $number =~ s/([A-Z])/substr('abc', int((ord($1)-65)\/10), 1) . ((ord($1)-65)%10)/ge;
    # CC4で不足分を補い、郵便番号と住所13コードをモジュラス19で検査する。
    my $payload = $postal_code . substr($number . ('d' x 13), 0, 13);
    my $sum = 0;
    $sum += index($symbols, $_) for split //, $payload;
    return '<' . $payload . substr($symbols, (19 - $sum % 19) % 19, 1) . '>';
}

1;
