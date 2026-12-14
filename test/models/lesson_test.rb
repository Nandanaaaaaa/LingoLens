require "test_helper"

class LessonTest < ActiveSupport::TestCase
  test "valid lesson with supported language and image" do
    lesson = build_lesson(target_language: "ja")
    assert lesson.valid?
    assert lesson.pending?
    assert_equal "Japanese", lesson.target_language_name
  end

  test "requires an attached image" do
    lesson = Lesson.new(target_language: "ja")
    assert_not lesson.valid?
    assert_includes lesson.errors[:image], "must be attached"
  end

  test "rejects unsupported image content types" do
    lesson = build_lesson(content_type: "text/plain", filename: "notes.txt")
    assert_not lesson.valid?
    assert_includes lesson.errors[:image], "must be a JPEG, PNG, or WebP image"
  end

  test "rejects unsupported target languages" do
    lesson = build_lesson(target_language: "xx")
    assert_not lesson.valid?
    assert_includes lesson.errors[:target_language], "is not included in the list"
  end

  test "language_options returns name and code pairs" do
    options = Lesson.language_options
    assert_includes options, [ "Japanese", "ja" ]
    assert_includes options, [ "Odia", "or" ]
  end

  private

  def build_lesson(target_language: "ja", content_type: "image/png", filename: "sample.png")
    lesson = Lesson.new(target_language: target_language)
    lesson.image.attach(
      io: StringIO.new("fake-image-bytes"),
      filename: filename,
      content_type: content_type
    )
    lesson
  end
end
