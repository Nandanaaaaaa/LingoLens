require "test_helper"

class LessonsProcessorTest < ActiveSupport::TestCase
  test "processes lesson image, persists detected objects and translations" do
    lesson = create_lesson_with_image(target_language: "ja")

    Lessons::Processor.new(lesson, custom_classes: [ "mango" ]).call
    lesson.reload

    assert lesson.completed?
    assert_nil lesson.error_message
    assert_equal 4, lesson.detected_objects.count

    cup = lesson.detected_objects.find_by!(label: "cup")
    ja = cup.translation_for("ja")
    assert_equal "カップ", ja.translated_text
    assert_equal "Kappu", ja.transliteration
    assert_equal "/kappɯ/", ja.ipa
    assert_includes ja.meaning, "container"
    assert_not_nil ja.example_sentence
    assert_not_nil ja.example_translation
  end

  test "language translator skips ML call when translations already exist" do
    lesson = create_lesson_with_image(target_language: "ja")
    Lessons::Processor.new(lesson).call

    counting_client = Object.new
    calls = 0
    counting_client.define_singleton_method(:enrich_labels) do |*_args|
      calls += 1
      []
    end

    # "ja" already cached -> 0 ML calls
    Lessons::LanguageTranslator.new(lesson, ml_client: counting_client).translate_to("ja")
    assert_equal 0, calls

    # "ml" not cached -> delegates to ML client
    Lessons::LanguageTranslator.new(lesson, ml_client: MlService::StubAdapter.new).translate_to("ml")
    cup = lesson.detected_objects.find_by!(label: "cup")
    assert_equal "കപ്പ്", cup.translation_for("ml").translated_text
  end

  test "marks lesson as failed when ML service raises MlService::Error" do
    lesson = create_lesson_with_image(target_language: "ja")
    failing_client = Object.new
    failing_client.define_singleton_method(:detect_objects) do |**_args|
      raise MlService::Error, "ML service is offline"
    end

    Lessons::Processor.new(lesson, ml_client: failing_client).call
    lesson.reload

    assert lesson.failed?
    assert_equal "ML service is offline", lesson.error_message
  end

  private

  def create_lesson_with_image(target_language:)
    lesson = Lesson.new(target_language: target_language)
    lesson.image.attach(
      io: StringIO.new("fake-image-bytes"),
      filename: "kitchen.png",
      content_type: "image/png"
    )
    lesson.save!
    lesson
  end
end
