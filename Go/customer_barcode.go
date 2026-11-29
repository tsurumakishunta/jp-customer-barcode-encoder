package customerbarcode

import (
	"math/big"
	"regexp"
	"strings"

	"golang.org/x/text/unicode/norm"
)

const symbols = "0123456789-abcdefgh"

var zipPattern = regexp.MustCompile("^[0-9]{3}-?[0-9]{4}$")
var kanji = regexp.MustCompile("[〇零一二三四五六七八九十百千万]+")
var tokenPattern = regexp.MustCompile("[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+")
var suffixes = []string{"丁目", "丁", "番地", "番", "号", "地割", "線", "の", "ノ"}
var hyphens = strings.NewReplacer("‐", "-", "‑", "-", "−", "-")
var omit = strings.NewReplacer("&", "", "/", "", "・", "", ".", "")

func normalize(s string) string {
	return strings.TrimSpace(hyphens.Replace(norm.NFKC.String(s)))
}

func letter(b byte) bool { return b >= 'A' && b <= 'Z' }

func kanjiNumber(value string) string {
	var literal strings.Builder
	total, section, digits := new(big.Int), new(big.Int), new(big.Int)
	for _, ch := range value {
		unit := strings.IndexRune("十百千万", ch)
		switch {
		case unit < 0:
			if ch == '零' {
				ch = '〇'
			}
			digit := strings.IndexRune("〇一二三四五六七八九", ch) / 3
			digits.Mul(digits, big.NewInt(10)).Add(digits, big.NewInt(int64(digit)))
			literal.WriteByte(byte('0' + digit))
		case ch == '万':
			section.Add(section, digits)
			if section.Sign() == 0 {
				section.SetInt64(1)
			}
			total.Add(total, section.Mul(section, big.NewInt(10000)))
			section.SetInt64(0)
			digits.SetInt64(0)
		default:
			if digits.Sign() == 0 {
				digits.SetInt64(1)
			}
			section.Add(section, digits.Mul(digits, big.NewInt([]int64{10, 100, 1000}[unit/3])))
			digits.SetInt64(0)
		}
	}
	if !strings.ContainsAny(value, "十百千万") {
		return literal.String()
	}
	return total.Add(total, section).Add(total, digits).String()
}

func resolveKanji(text string) string {
	// Goの正規表現に先読みはないので、マッチ直後に対象語があるか確認する。
	var result strings.Builder
	cursor := 0
	for _, span := range kanji.FindAllStringIndex(text, -1) {
		for _, suffix := range suffixes {
			if strings.HasPrefix(text[span[1]:], suffix) {
				result.WriteString(text[cursor:span[0]])
				result.WriteString(kanjiNumber(text[span[0]:span[1]]))
				cursor = span[1]
				break
			}
		}
	}
	result.WriteString(text[cursor:])
	return result.String()
}

// Encode は町域名以降の住所をフォント用文字列に変換する。
func Encode(postalCode, address string) string {
	zip := strings.TrimSpace(strings.TrimPrefix(normalize(postalCode), "〒"))
	text := normalize(address)
	if !zipPattern.MatchString(zip) || strings.HasSuffix(zip, "00") || text == "" {
		return ""
	}
	text = resolveKanji(omit.Replace(strings.ToUpper(text)))
	var number []byte
	previousNumber := false
	for _, token := range tokenPattern.FindAllString(text, -1) {
		numeric := token[0] >= '0' && token[0] <= '9'
		if numeric || (len(token) == 1 && letter(token[0]) && !(token == "F" && previousNumber)) {
			number = append(number, token...)
		} else if len(number) > 0 && number[len(number)-1] != '-' {
			number = append(number, '-')
		}
		previousNumber = numeric
	}
	number = []byte(strings.TrimRight(string(number), "-"))
	var field []byte
	for i, ch := range number {
		if ch == '-' && ((i > 0 && letter(number[i-1])) || (i+1 < len(number) && letter(number[i+1]))) {
			continue
		}
		if letter(ch) {
			offset := ch - 'A'
			field = append(field, "abc"[offset/10], '0'+offset%10)
		} else {
			field = append(field, ch)
		}
		if len(field) >= 13 {
			break
		}
	}
	// 展開後はASCIIなので、バイト数で13コードにそろえられる。
	payload := strings.ReplaceAll(zip, "-", "") + (string(field) + strings.Repeat("d", 13))[:13]
	sum := 0
	for _, ch := range payload {
		sum += strings.IndexRune(symbols, ch)
	}
	return "<" + payload + string(symbols[(19-sum%19)%19]) + ">"
}
