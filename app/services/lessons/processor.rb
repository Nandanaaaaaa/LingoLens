module Lessons
  # Orchestrates the full ML processing pipeline for a Lesson:
  # 1. Mark processing & broadcast live UI update
  # 2. Run object detection on the Active Storage image
  # 3. Persist DetectedObject records
  # 4. Translate & enrich labels for Lesson#target_language
  # 5. Mark completed (or failed) & broadcast final UI update
  class Processor
    def initialize(lesson, custom_classes: nil, ml_client: MlService::Client.build)
      @lesson = lesson
      @custom_classes = custom_classes
      @ml_client = ml_client
    end

    def call
      @lesson.update!(status: :processing, error_message: nil)
      broadcast_update

      detections = detect_from_attachment

      ActiveRecord::Base.transaction do
        @lesson.detected_objects.destroy_all
        detections.each do |detection|
          @lesson.detected_objects.create!(
            label: detection.label,
            confidence: detection.confidence,
            bbox_x: detection.bbox_x,
            bbox_y: detection.bbox_y,
            bbox_width: detection.bbox_width,
            bbox_height: detection.bbox_height
          )
        end
      end

      if detections.any?
        Lessons::LanguageTranslator.new(@lesson, ml_client: @ml_client).translate_to(@lesson.target_language)
      end

      @lesson.completed!
      broadcast_update
    rescue MlService::Error, ActiveRecord::ActiveRecordError => e
      @lesson.update(status: :failed, error_message: e.message)
      broadcast_update
    end

    private

    def detect_from_attachment
      unless @lesson.image.attached?
        raise MlService::Error, "Lesson has no attached image"
      end

      @lesson.image.open do |tempfile|
        @ml_client.detect_objects(
          file: tempfile,
          filename: @lesson.image.filename.to_s,
          content_type: @lesson.image.content_type,
          custom_classes: @custom_classes
        )
      end
    end

    def broadcast_update
      fresh_lesson = Lesson.includes(detected_objects: :translations).find(@lesson.id)
      Turbo::StreamsChannel.broadcast_replace_to(
        fresh_lesson,
        target: ActionView::RecordIdentifier.dom_id(fresh_lesson, :workspace),
        partial: "lessons/workspace",
        locals: { lesson: fresh_lesson, active_language: fresh_lesson.target_language }
      )
    end
  end
end
