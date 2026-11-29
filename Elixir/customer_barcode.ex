defmodule CustomerBarcode do
  @moduledoc "町域名以降の住所からJP Customer Barcodeフォント用の文字列を生成する。"
  @symbols "0123456789-abcdefgh"
  @kanji_digits "〇一二三四五六七八九" |> String.graphemes() |> Enum.with_index() |> Map.new() |> Map.put("零", 0)
  @units %{"十" => 10, "百" => 100, "千" => 1000, "万" => 10000}

  def encode(postal_code, address) do
    zip = Regex.replace(~r/\A〒\s*/u, normalize(postal_code), "")
    text = normalize(address)

    if not Regex.match?(~r/\A[0-9]{3}-?[0-9]{4}\z/, zip) or String.ends_with?(zip, "00") or text == "" do
      ""
    else
      # 英字展開後に13コードで切る。残りが制御コードだけになることもある。
      expanded = Regex.replace(~r/[A-Z]/, extract(text), fn <<letter>> ->
        offset = letter - ?A
        <<(?a + div(offset, 10)), (?0 + rem(offset, 10))>>
      end)
      payload = String.replace(zip, "-", "") <> binary_part(expanded <> String.duplicate("d", 13), 0, 13)
      sum = payload |> :binary.bin_to_list() |> Enum.reduce(0, fn c, acc -> acc + value(c) end)
      "<" <> payload <> binary_part(@symbols, Integer.mod(-sum, 19), 1) <> ">"
    end
  end

  defp normalize(nil), do: ""
  defp normalize(text) do
    text |> String.normalize(:nfkc) |> String.replace(~r/[‐‑−]/u, "-") |> String.trim()
  end

  defp value(c) when c in ?0..?9, do: c - ?0
  defp value(?-), do: 10
  defp value(c), do: c - ?a + 11

  defp extract(text) do
    text = text |> String.upcase() |> String.replace(~r/[&\/・.]/u, "")
    text = Regex.replace(~r/[〇零一二三四五六七八九十百千万]+(?=丁目|丁|番地|番|号|地割|線|の|ノ)/u, text, &kanji_number/1)

    {number, _} =
      Regex.scan(~r/[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+/u, text)
      |> Enum.reduce({"", false}, fn [token], {number, previous_number} ->
        numeric = Regex.match?(~r/\A[0-9]/, token)
        letter = Regex.match?(~r/\A[A-Z]\z/, token)

        # 数字直後の単独Fは階数として扱い、後続データとの区切りを残す。
        next = cond do
          numeric or (letter and not (token == "F" and previous_number)) -> number <> token
          number != "" and not String.ends_with?(number, "-") -> number <> "-"
          true -> number
        end

        {next, numeric}
      end)

    number |> String.trim_trailing("-") |> String.replace(~r/(?<=[A-Z])-|-(?=[A-Z])/, "")
  end

  defp kanji_number(text) do
    chars = String.graphemes(text)
    if Enum.all?(chars, &Map.has_key?(@kanji_digits, &1)) do
      Enum.map_join(chars, &Integer.to_string(Map.fetch!(@kanji_digits, &1)))
    else
      {total, section, digits} = Enum.reduce(chars, {0, 0, 0}, fn
        "万", {total, section, digits} ->
          part = section + digits
          {total + (if part == 0, do: 1, else: part) * 10000, 0, 0}
        ch, {total, section, digits} ->
          case Map.fetch(@units, ch) do
            {:ok, unit} -> {total, section + (if digits == 0, do: 1, else: digits) * unit, 0}
            :error -> {total, section, digits * 10 + Map.fetch!(@kanji_digits, ch)}
          end
      end)
      Integer.to_string(total + section + digits)
    end
  end
end
