require "test_helper"

class ProcessLessonJobTest < ActiveJob::TestCase
  test "executes processor for existing lesson" do
    lesson = Lesson.new(target_language: "ja")
    lesson.image.attach(
      io: StringIO.new("fake-image-bytes"),
      filename: "kitchen.png",
      content_type: "image/png"
    )
    lesson.save!

    ProcessLessonJob.perform_now(lesson.id)
    lesson.reload

    assert lesson.completed?
    assert lesson.detected_objects.any?
  end
end
