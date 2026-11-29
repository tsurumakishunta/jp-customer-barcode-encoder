# 組み込み時の注意
# CSVは必要な場合だけ初期化時に読み込み、BOM付きUTF-8も扱う。
# 住所全体の場合は郵便番号で町域候補を絞り、最長一致を採用する。括弧内の条件は照合しない。
# 空欄・不正な郵便番号・町域不一致は空文字を返す。郵便番号の先頭ゼロは文字列のまま保つ。
# 英字展開後に切り詰めるため、13コード目に制御コードだけが残る場合も正しく扱える。

require 'csv'

class CustomerBarcode
  SYMBOLS = '0123456789-abcdefgh'.freeze
  KANJI = '〇一二三四五六七八九'.freeze
  UNITS = { '十' => 10, '百' => 100, '千' => 1000, '万' => 10000 }.freeze

  # CSV指定時は住所全体、未指定時は町域名以降を受け取る。
  def initialize(csv_path = nil)
    return unless csv_path

    @towns = Hash.new { |h, k| h[k] = [] }
    CSV.foreach(csv_path, encoding: 'bom|utf-8') do |row|
      raise ArgumentError, '郵便番号CSVの形式が不正です' unless row.length == 15 && row[2]&.match?(/\A[0-9]{7}\z/)
      town = normalize(row[8])
      next if town.start_with?('以下に掲載がない場合') || town.include?('一円')
      town = town.split('(', 2).first.to_s
      @towns[row[2]] << normalize(row[6] + row[7] + town).strip unless town.empty?
    end
  end

  def encode(postal_code, address)
    zip = normalize(postal_code.to_s).strip.sub(/\A〒[[:space:]]*/, '')
    return '' unless zip.match?(/\A[0-9]{3}-?[0-9]{4}\z/) && !zip.end_with?('00')

    address = normalize(address.to_s).strip
    if @towns
      # 郵便番号と住所の両方に一致する最長の町域名で分割する。
      prefix = @towns.fetch(zip.delete('-'), []).select { |town| address.start_with?(town) }.max_by(&:length)
      return '' unless prefix
      address = address[prefix.length..].strip
    end
    return '' if address.empty?

    # 住所表示番号を13コードにそろえる。末尾の英字は制御コードだけ残る場合がある。
    field = extract(address).gsub(/[A-Z]/) do |letter|
      offset = letter.ord - 'A'.ord
      'abc'[offset / 10] + (offset % 10).to_s
    end
    payload = zip.delete('-') + field[0, 13].ljust(13, 'd')
    # 住所の埋め草も含めた総和を19の倍数にする。
    sum = payload.each_char.sum { |c| SYMBOLS.index(c) }
    "<#{payload}#{SYMBOLS[(19 - sum % 19) % 19]}>"
  end

  private

  def normalize(text)
    text.unicode_normalize(:nfkc).tr('‐‑−', '---')
  end

  def extract(address)
    text = address.tr('a-z', 'A-Z').delete('&/・.')
    text = text.gsub(/[〇零一二三四五六七八九十百千万]+(?=丁目|丁|番地|番|号|地割|線|の|ノ)/) { |n| kanji_number(n) }
    result = +''
    previous_number = false
    # 連続英字は区切りにする。数字直後の単独Fは階数として除外する。
    text.scan(/[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+/).each do |token|
      number = token.match?(/\A[0-9]/)
      if number || (token.match?(/\A[A-Z]\z/) && !(token == 'F' && previous_number))
        result << token
      elsif !result.empty? && !result.end_with?('-')
        result << '-'
      end
      previous_number = number
    end
    result.sub(/-\z/, '').gsub(/(?<=[A-Z])-|-(?=[A-Z])/, '')
  end

  def kanji_number(text)
    return text.tr('零' + KANJI, '00123456789') unless text.match?(/[十百千万]/)

    total = section = digits = 0
    text.each_char do |c|
      if c == '万'
        section += digits
        total += (section.zero? ? 1 : section) * UNITS[c]
        section = digits = 0
      elsif UNITS.key?(c)
        section += (digits.zero? ? 1 : digits) * UNITS[c]
        digits = 0
      else
        digits = digits * 10 + KANJI.index(c == '零' ? '〇' : c)
      end
    end
    (total + section + digits).to_s
  end
end
