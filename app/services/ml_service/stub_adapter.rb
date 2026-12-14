module MlService
  # Deterministic offline adapter used in automated tests (and when ML_ADAPTER=stub)
  # so Rails models, jobs, and UI can be verified without running Python models.
  class StubAdapter
    SAMPLE_DETECTIONS = [
      Detection.new(label: "cup", confidence: 0.88, bbox_x: 0.72, bbox_y: 0.60, bbox_width: 0.13, bbox_height: 0.14),
      Detection.new(label: "kettle", confidence: 0.85, bbox_x: 0.53, bbox_y: 0.41, bbox_width: 0.19, bbox_height: 0.28),
      Detection.new(label: "toaster", confidence: 0.81, bbox_x: 0.27, bbox_y: 0.46, bbox_width: 0.22, bbox_height: 0.22)
    ].freeze

    SAMPLE_VOCABULARY = {
      "cup" => {
        meaning: "A small open container used for drinking.",
        example_en: "I drink coffee from this cup.",
        translations: {
          "ja" => { text: "カップ", romaji: "Kappu", ipa: "/kappɯ/", ex: "このカップでコーヒーを飲みます。" },
          "en" => { text: "Cup", romaji: nil, ipa: "/kʌp/", ex: "I drink coffee from this cup." },
          "ml" => { text: "കപ്പ്", romaji: "kappŭ", ipa: nil, ex: "ഞാൻ ഈ കപ്പിൽ കാപ്പി കുടിക്കുന്നു." },
          "zh" => { text: "杯子", romaji: "bēi zi", ipa: nil, ex: "我用这个杯子喝咖啡。" },
          "pt" => { text: "Xícara", romaji: nil, ipa: nil, ex: "Eu bebo café nesta xícara." },
          "ru" => { text: "Чашка", romaji: "Chashka", ipa: nil, ex: "Я пью кофе из этой чашки." },
          "or" => { text: "କପ୍", romaji: "kap", ipa: nil, ex: "ମୁଁ ଏହି କପ୍‌ରେ କଫି ପିଏ।" }
        }
      },
      "kettle" => {
        meaning: "A metal pot with a spout and handle for boiling water.",
        example_en: "The kettle boils water for tea.",
        translations: {
          "ja" => { text: "やかん", romaji: "Yakan", ipa: "/jakaɴ/", ex: "やかんでお茶のお湯を沸かします。" },
          "en" => { text: "Kettle", romaji: nil, ipa: "/ˈkɛtəl/", ex: "The kettle boils water for tea." },
          "ml" => { text: "കെറ്റിൽ", romaji: "keṟṟil", ipa: nil, ex: "ചായയ്ക്കുള്ള വെള്ളം കെറ്റിലിൽ തിളപ്പിക്കുന്നു." },
          "zh" => { text: "水壶", romaji: "shuǐ hú", ipa: nil, ex: "水壶用来烧泡茶的水。" },
          "pt" => { text: "Chaleira", romaji: nil, ipa: nil, ex: "A chaleira ferve água para o chá." },
          "ru" => { text: "Чайник", romaji: "Chaynik", ipa: nil, ex: "Чайник кипятит воду для чая." },
          "or" => { text: "କେଟଲି", romaji: "keṭali", ipa: nil, ex: "ଚା ପାଇଁ କେଟଲିରେ ପାଣି ଫୁଟେ।" }
        }
      },
      "toaster" => {
        meaning: "A kitchen appliance for browning slices of bread.",
        example_en: "Two slices of bread are in the toaster.",
        translations: {
          "ja" => { text: "トースター", romaji: "Tōsutā", ipa: "/toːsɯtaː/", ex: "トースターの中にパンが二枚あります。" },
          "en" => { text: "Toaster", romaji: nil, ipa: "/ˈtoʊstər/", ex: "Two slices of bread are in the toaster." },
          "ml" => { text: "ടോസ്റ്റർ", romaji: "ṭōsṟṟar", ipa: nil, ex: "ടോസ്റ്ററിൽ രണ്ട് കഷ്ണം ബ്രെഡ് ഉണ്ട്." },
          "zh" => { text: "烤面包机", romaji: "kǎo miàn bāo jī", ipa: nil, ex: "烤面包机里有两片面包。" },
          "pt" => { text: "Torradeira", romaji: nil, ipa: nil, ex: "Há duas fatias de pão na torradeira." },
          "ru" => { text: "Тостер", romaji: "Toster", ipa: nil, ex: "В тостере два ломтика хлеба." },
          "or" => { text: "ଟୋଷ୍ଟର", romaji: "ṭosṭara", ipa: nil, ex: "ଟୋଷ୍ଟରରେ ଦୁଇ ଖଣ୍ଡ ପାଉଁରୁଟି ଅଛି।" }
        }
      }
    }.freeze

    def detect_objects(file:, filename:, content_type:, confidence: 0.25, custom_classes: nil)
      detections = SAMPLE_DETECTIONS.select { |item| item.confidence >= confidence }
      Array(custom_classes).each_with_index do |label, index|
        next if detections.any? { |d| d.label.casecmp?(label) }

        detections << Detection.new(
          label: label.downcase,
          confidence: [ 0.75 - (index * 0.05), 0.3 ].max,
          bbox_x: 0.1,
          bbox_y: 0.1,
          bbox_width: 0.2,
          bbox_height: 0.2
        )
      end
      detections
    end

    def enrich_labels(labels, target_language:)
      Array(labels).map do |label|
        key = label.to_s.downcase
        entry = SAMPLE_VOCABULARY[key]

        if entry && entry[:translations][target_language]
          tr = entry[:translations][target_language]
          VocabularyEntry.new(
            label: key,
            language_code: target_language,
            translated_text: tr[:text],
            transliteration: tr[:romaji],
            ipa: tr[:ipa],
            meaning: entry[:meaning],
            example_sentence: tr[:ex],
            example_translation: entry[:example_en]
          )
        else
          VocabularyEntry.new(
            label: key,
            language_code: target_language,
            translated_text: "#{key.capitalize} (#{target_language})",
            transliteration: key,
            ipa: nil,
            meaning: "An everyday object (#{key}).",
            example_sentence: "This is a #{key}.",
            example_translation: "This is a #{key}."
          )
        end
      end
    end
  end
end
