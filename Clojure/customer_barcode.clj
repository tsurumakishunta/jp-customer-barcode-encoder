(ns customer-barcode
  (:require [clojure.string :as str])
  (:import [java.text Normalizer Normalizer$Form]
           [java.util Locale]))

(def ^:private symbols "0123456789-abcdefgh")
(def ^:private digits (assoc (zipmap "〇一二三四五六七八九" (range 10)) \零 0))
(def ^:private units {\十 10 \百 100 \千 1000})

(defn- normalize [value]
  (-> (Normalizer/normalize (or value "") Normalizer$Form/NFKC)
      (str/replace #"[‐‑−]" "-")
      (str/replace #"(?U)\A\s+|\s+\z" "")))

(defn- kanji-number [value]
  (if (every? #(contains? digits %) value)
    ;; 単位のない並びは先頭ゼロを残す。
    (apply str (map digits value))
    (let [[total section digits-before-unit]
          (reduce (fn [[total section n] ch]
                    (cond
                      (= ch \万)
                      (let [part (+ section n)]
                        [(+ total (* (if (zero? part) 1 part) 10000)) 0N 0N])
                      (contains? units ch)
                      [total (+ section (* (if (zero? n) 1 n) (units ch))) 0N]
                      :else
                      [total section (+ (* n 10) (digits ch))]))
                  [0N 0N 0N] value)]
      (str (+ total section digits-before-unit)))))

(defn- address-number [address]
  (let [text (-> (.toUpperCase ^String address Locale/ROOT)
                 (str/replace #"[&/・.]" "")
                 (str/replace #"[〇零一二三四五六七八九十百千万]+(?=丁目|丁|番地|番|号|地割|線|の|ノ)" kanji-number))
        [number _] (reduce (fn [[result previous-number] token]
                             (let [numeric (boolean (re-find #"^[0-9]" token))
                                   letter (boolean (re-matches #"[A-Z]" token))]
                               ;; 階数のFと連続英字は住所データの区切りにする。
                               [(cond
                                  (or numeric (and letter (not (and (= token "F") previous-number)))) (str result token)
                                  (and (seq result) (not (str/ends-with? result "-"))) (str result "-")
                                  :else result)
                                numeric]))
                           ["" false] (re-seq #"[A-Z]+|[0-9]+|-+|[^A-Z0-9-]+" text))]
    (-> number (str/replace #"-$" "") (str/replace #"(?<=[A-Z])-|-(?=[A-Z])" ""))))

(defn encode
  "郵便番号と町域名以降の住所から印字用文字列を返す。"
  [postal-code address]
  (let [zip (str/replace (normalize postal-code) #"(?U)\A〒\s*" "")
        text (normalize address)]
    (if (or (not (re-matches #"[0-9]{3}-?[0-9]{4}" zip)) (str/ends-with? zip "00") (empty? text))
      ""
      (let [expanded (str/replace (address-number text) #"[A-Z]"
                                  (fn [letter]
                                    (let [offset (- (int (first letter)) 65)]
                                      (str (nth "abc" (quot offset 10)) (mod offset 10)))))
            ;; 住所を13コードにそろえてから、郵便番号を含む20コードを合計する。
            payload (str (str/replace zip "-" "") (subs (str expanded (apply str (repeat 13 "d"))) 0 13))
            total (reduce + (map #(.indexOf ^String symbols (int %)) payload))]
        (str "<" payload (nth symbols (mod (- total) 19)) ">")))))
