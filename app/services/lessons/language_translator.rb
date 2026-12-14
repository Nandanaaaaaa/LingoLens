module Lessons
  # Translates and enriches all detected objects in a Lesson for a target language,
  # skipping objects that already have a cached Translation record in SQLite.
  class LanguageTranslator
    def initialize(lesson, ml_client: MlService::Client.build)
      @lesson = lesson
      @ml_client = ml_client
    end

    def translate_to(language_code)
      unless Lesson::SUPPORTED_LANGUAGES.key?(language_code)
        raise ArgumentError, "Unsupported language code: #{language_code}"
      end

      objects = @lesson.detected_objects.includes(:translations).to_a
      missing = objects.select { |obj| obj.translation_for(language_code).nil? }
      return if missing.empty?

      unique_labels = missing.map { |obj| obj.label.downcase }.uniq
      entries = @ml_client.enrich_labels(unique_labels, target_language: language_code)
      entries_by_label = entries.index_by { |entry| entry.label.downcase }

      ActiveRecord::Base.transaction do
        missing.each do |detected_object|
          entry = entries_by_label[detected_object.label.downcase]
          next unless entry

          detected_object.translations.create!(
            language_code: language_code,
            translated_text: entry.translated_text,
            transliteration: entry.transliteration,
            ipa: entry.ipa,
            meaning: entry.meaning,
            example_sentence: entry.example_sentence,
            example_translation: entry.example_translation
          )
        end
      end
    end
  end
end
