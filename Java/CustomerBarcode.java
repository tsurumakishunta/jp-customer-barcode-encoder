import java.math.BigInteger;
import java.text.Normalizer;
import java.util.Locale;
import java.util.regex.Pattern;

public final class CustomerBarcode {
    private static final String SYMBOLS = "0123456789-abcdefgh";
    private static final Pattern KANJI = Pattern.compile("[〇零一二三四五六七八九十百千万]+(?=丁目|丁|番地|番|号|地割|線|の|ノ)");
    private static final Pattern TOKENS = Pattern.compile("[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+");

    private CustomerBarcode() {}

    /** 郵便番号と町域名以降の住所からフォントに渡す文字列を生成する。 */
    public static String encode(String postalCode, String address) {
        String zip = normalize(postalCode).replaceFirst("\\A〒\\s*", "");
        String text = normalize(address);
        if (!zip.matches("[0-9]{3}-?[0-9]{4}") || zip.endsWith("00") || text.isEmpty()) return "";
        text = text.toUpperCase(Locale.ROOT).replaceAll("[&/・.]", "");
        text = KANJI.matcher(text).replaceAll(m -> kanjiNumber(m.group()));
        var matcher = TOKENS.matcher(text);
        var number = new StringBuilder();
        boolean previousNumber = false;
        while (matcher.find()) {
            String token = matcher.group();
            char first = token.charAt(0);
            boolean numeric = first >= '0' && first <= '9';
            boolean letter = token.length() == 1 && first >= 'A' && first <= 'Z';
            // 数字直後の単独Fは階数とみなし、次の情報との区切りにする。
            if (numeric || (letter && !(first == 'F' && previousNumber))) number.append(token);
            else if (number.length() > 0 && number.charAt(number.length() - 1) != '-') number.append('-');
            previousNumber = numeric;
        }
        String extracted = number.toString().replaceFirst("-$", "").replaceAll("(?<=[A-Z])-|-(?=[A-Z])", "");
        var field = new StringBuilder();
        for (char ch : extracted.toCharArray()) {
            if (ch >= 'A' && ch <= 'Z') {
                int offset = ch - 'A';
                field.append("abc".charAt(offset / 10)).append(offset % 10);
            } else field.append(ch);
            if (field.length() >= 13) break;
        }
        // 英字は2コード展開後に切る。空きコードはCC4として補完する。
        String payload = zip.replace("-", "") + (field + "d".repeat(13)).substring(0, 13);
        int sum = payload.chars().map(SYMBOLS::indexOf).sum();
        return "<" + payload + SYMBOLS.charAt(Math.floorMod(-sum, 19)) + ">";
    }

    private static String normalize(String value) {
        return value == null ? "" : Normalizer.normalize(value, Normalizer.Form.NFKC)
            .replace('‐', '-').replace('‑', '-').replace('−', '-').strip();
    }

    private static String kanjiNumber(String value) {
        BigInteger total = BigInteger.ZERO, section = BigInteger.ZERO, digits = BigInteger.ZERO;
        var literal = new StringBuilder();
        for (char ch : value.toCharArray()) {
            int unit = "十百千万".indexOf(ch);
            if (unit < 0) {
                int digit = ch == '零' ? 0 : "〇一二三四五六七八九".indexOf(ch);
                digits = digits.multiply(BigInteger.TEN).add(BigInteger.valueOf(digit));
                literal.append(digit);
            } else {
                if (unit == 3) {
                    section = section.add(digits);
                    total = total.add((section.signum() == 0 ? BigInteger.ONE : section).multiply(BigInteger.valueOf(10000)));
                    section = BigInteger.ZERO;
                } else {
                    section = section.add((digits.signum() == 0 ? BigInteger.ONE : digits)
                        .multiply(BigInteger.valueOf(new int[]{10, 100, 1000}[unit])));
                }
                digits = BigInteger.ZERO;
            }
        }
        // 単位のない漢数字列は先頭ゼロを維持する。
        return literal.length() == value.length() ? literal.toString() : total.add(section).add(digits).toString();
    }
}
