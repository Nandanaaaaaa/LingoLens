require "test_helper"

class SavedWordTest < ActiveSupport::TestCase
  test "saves a translation and increments review count" do
    detected_object = DetectedObject.create!(
      lesson: lessons(:one),
      label: "cup",
      confidence: 0.89,
      bbox_x: 0.2,
      bbox_y: 0.3,
      bbox_width: 0.15,
      bbox_height: 0.2
    )
    translation = Translation.create!(
      detected_object: detected_object,
      language_code: "ja",
      translated_text: "カップ",
      transliteration: "Kappu",
      ipa: "/kappɯ/",
      meaning: "A small container used for drinking.",
      example_sentence: "コーヒーを飲みます。",
      example_translation: "I drink coffee."
    )

    saved_word = SavedWord.create!(translation: translation)
    assert translation.saved?
    assert_equal 0, saved_word.review_count

    saved_word.mark_reviewed!
    assert_equal 1, saved_word.review_count
    assert_not_nil saved_word.last_reviewed_at
  end
end
