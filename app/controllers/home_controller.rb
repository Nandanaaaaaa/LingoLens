class HomeController < ApplicationController
  def index
    @recent_lessons = Lesson
      .joins(translations: :saved_word)
      .with_attached_image
      .distinct
      .order(created_at: :desc)
      .limit(6)
    @supported_languages = Lesson::SUPPORTED_LANGUAGES.values
  end
end
