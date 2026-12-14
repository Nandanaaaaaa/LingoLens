class ProcessLessonJob < ApplicationJob
  queue_as :default

  def perform(lesson_id, custom_classes: nil)
    lesson = Lesson.find_by(id: lesson_id)
    return unless lesson

    Lessons::Processor.new(lesson, custom_classes: custom_classes).call
  end
end
