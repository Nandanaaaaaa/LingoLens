module MlService
  VocabularyEntry = Data.define(
    :label,
    :language_code,
    :translated_text,
    :transliteration,
    :ipa,
    :meaning,
    :example_sentence,
    :example_translation
  )
end
