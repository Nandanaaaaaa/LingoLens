require "test_helper"

class TranslationTest < ActiveSupport::TestCase
  test "enforces unique language_code per detected object" do
    detected_object = DetectedObject.create!(
      lesson: lessons(:one),
      label: "apple",
      confidence: 0.95,
      bbox_x: 0.1,
      bbox_y: 0.1,
      bbox_width: 0.2,
      bbox_height: 0.2
    )

    first = Translation.create!(
      detected_object: detected_object,
      language_code: "ja",
      translated_text: "りんご"
    )
    assert_equal "Japanese", first.language_name

    duplicate = Translation.new(
      detected_object: detected_object,
      language_code: "ja",
      translated_text: "リンゴ"
    )
    assert_not duplicate.valid?
    assert duplicate.errors[:language_code].any?
  end
end
