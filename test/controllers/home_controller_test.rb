require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get root_url
    assert_response :success
    assert_select "h1", "Discover the World Through Images"
  end

  test "shows only lessons that have saved vocabulary" do
    unsaved_lesson = create_completed_lesson(target_language: "ja")
    saved_lesson = create_completed_lesson(target_language: "ml")

    translation = saved_lesson.detected_objects.find_by!(label: "cup").translation_for("ml")
    SavedWord.create!(translation: translation)

    get root_url
    assert_response :success
    assert_select "a[href='#{lesson_path(saved_lesson)}']"
    assert_select "a[href='#{lesson_path(unsaved_lesson)}']", count: 0
  end

  private

  def create_completed_lesson(target_language:)
    lesson = Lesson.new(target_language: target_language)
    lesson.image.attach(
      io: StringIO.new("fake-png-content"),
      filename: "sample.png",
      content_type: "image/png"
    )
    lesson.save!
    Lessons::Processor.new(lesson).call
    lesson
  end
end
