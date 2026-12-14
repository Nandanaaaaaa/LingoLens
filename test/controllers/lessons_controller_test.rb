require "test_helper"

class LessonsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  test "should get new" do
    get new_lesson_url
    assert_response :success
    assert_select "h1", "Create a New Lesson"
  end

  test "creates lesson and enqueues ProcessLessonJob" do
    image = Rack::Test::UploadedFile.new(
      StringIO.new("fake-png-content"),
      "image/png",
      original_filename: "desk.png"
    )

    assert_enqueued_with(job: ProcessLessonJob) do
      assert_difference("Lesson.count", 1) do
        post lessons_url, params: {
          lesson: { target_language: "ja", image: image, custom_classes: "mango, mug" }
        }
      end
    end

    lesson = Lesson.order(:id).last
    assert_redirected_to lesson_url(lesson)
    assert_equal "pending", lesson.status
    assert lesson.image.attached?
  end

  test "renders unprocessable_entity when image is missing" do
    assert_no_difference("Lesson.count") do
      post lessons_url, params: { lesson: { target_language: "ja" } }
    end

    assert_response :unprocessable_entity
  end

  test "should show completed lesson with interactive bounding boxes and vocabulary card" do
    lesson = Lesson.new(target_language: "ja")
    lesson.image.attach(
      io: StringIO.new("fake-png-content"),
      filename: "kitchen.png",
      content_type: "image/png"
    )
    lesson.save!
    Lessons::Processor.new(lesson).call

    get lesson_url(lesson)
    assert_response :success
    assert_select ".bbox-overlay", count: 3
    assert_select ".chip", count: 3
    assert_select ".vocab-word", text: "カップ"

    rendered_broadcast = ApplicationController.render(
      partial: "lessons/workspace",
      locals: { lesson: lesson, active_language: lesson.target_language }
    )
    assert_includes rendered_broadcast, "/rails/active_storage/blobs/"
    assert_not_includes rendered_broadcast, "http://example.org"
  end

  test "translates completed lesson into another target language" do
    lesson = Lesson.new(target_language: "ja")
    lesson.image.attach(
      io: StringIO.new("fake-png-content"),
      filename: "kitchen.png",
      content_type: "image/png"
    )
    lesson.save!
    Lessons::Processor.new(lesson).call

    post translate_lesson_url(lesson), params: { target_language: "ml" }
    assert_redirected_to lesson_url(lesson, language: "ml")

    follow_redirect!
    assert_response :success
    assert_select ".vocab-word", text: "കപ്പ്"
  end

  test "destroys lesson and cascades to detected objects, translations, and saved words" do
    lesson = Lesson.new(target_language: "ja")
    lesson.image.attach(
      io: StringIO.new("fake-png-content"),
      filename: "kitchen.png",
      content_type: "image/png"
    )
    lesson.save!
    Lessons::Processor.new(lesson).call
    translation = lesson.detected_objects.find_by!(label: "cup").translation_for("ja")
    SavedWord.create!(translation: translation)

    assert_difference("Lesson.count", -1) do
      assert_difference("DetectedObject.count", -3) do
        assert_difference("Translation.count", -3) do
          assert_difference("SavedWord.count", -1) do
            delete lesson_url(lesson)
          end
        end
      end
    end

    assert_redirected_to root_url
    assert_response :see_other
  end
end
