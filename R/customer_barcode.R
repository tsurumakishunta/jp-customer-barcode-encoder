# 入力は郵便番号と町域名以降の住所。NFKCにはstringiを使用する。
customer_barcode <- function(postal_code, address) {
  symbols <- strsplit("0123456789-abcdefgh", "", fixed = TRUE)[[1]]
  normalize <- function(x) {
    if (is.null(x) || length(x) != 1L || is.na(x)) return("")
    stringi::stri_trim_both(chartr("‐‑−", "---", stringi::stri_trans_nfkc(x)))
  }
  zip <- sub("^〒\\s*", "", normalize(postal_code), perl = TRUE)
  text <- normalize(address)
  if (!grepl("\\A[0-9]{3}-?[0-9]{4}\\z", zip, perl = TRUE) || endsWith(zip, "00") || text == "") return("")

  # 指定語の直前にある漢数字だけを変換する。単位なしでは先頭ゼロを保持する。
  kanji_number <- function(token) {
    if (!grepl("[十百千万]", token)) return(chartr("〇零一二三四五六七八九", "00123456789", token))
    total <- section <- digits <- 0
    units <- c("十" = 10, "百" = 100, "千" = 1000)
    for (ch in strsplit(token, "", fixed = TRUE)[[1]]) {
      if (ch == "万") {
        section <- section + digits
        total <- total + (if (section == 0) 1 else section) * 10000
        section <- digits <- 0
      } else if (ch %in% names(units)) {
        section <- section + (if (digits == 0) 1 else digits) * units[[ch]]
        digits <- 0
      } else {
        digits <- digits * 10 + as.integer(chartr("〇零一二三四五六七八九", "00123456789", ch))
      }
    }
    format(total + section + digits, scientific = FALSE, trim = TRUE)
  }
  text <- gsub("[&/・.]", "", stringi::stri_trans_toupper(text, locale = "en"))
  positions <- gregexpr("[〇零一二三四五六七八九十百千万]+(?=丁目|丁|番地|番|号|地割|線|の|ノ)", text, perl = TRUE)
  regmatches(text, positions) <- lapply(regmatches(text, positions), function(x) vapply(x, kanji_number, ""))
  tokens <- regmatches(text, gregexpr("[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+", text))[[1]]
  number <- ""
  previous_number <- FALSE
  for (token in tokens) {
    numeric <- grepl("^[0-9]", token)
    if (numeric || (grepl("^[A-Z]$", token) && !(token == "F" && previous_number))) {
      number <- paste0(number, token)
    } else if (nchar(number) > 0L && !endsWith(number, "-")) {
      number <- paste0(number, "-")
    }
    previous_number <- numeric
  }
  number <- gsub("(?<=[A-Z])-|-(?=[A-Z])", "", sub("-$", "", number), perl = TRUE)
  field <- paste(vapply(strsplit(number, "", fixed = TRUE)[[1]], function(ch) {
    offset <- match(ch, LETTERS)
    if (is.na(offset)) return(ch)
    offset <- offset - 1L
    paste0(substr("abc", offset %/% 10L + 1L, offset %/% 10L + 1L), offset %% 10L)
  }, ""), collapse = "")
  # 英字は展開後に13コードへ切り詰め、CC4で不足分を補う。
  payload <- paste0(sub("-", "", zip, fixed = TRUE), substr(paste0(field, strrep("d", 13)), 1L, 13L))
  sum <- sum(match(strsplit(payload, "", fixed = TRUE)[[1]], symbols) - 1L)
  paste0("<", payload, symbols[1L + (19L - sum %% 19L) %% 19L], ">")
}
