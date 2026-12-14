class Translation < ApplicationRecord
  belongs_to :detected_object
  has_one :saved_word, dependent: :destroy

  validates :language_code,
            presence: true,
            inclusion: { in: Lesson::SUPPORTED_LANGUAGES.keys },
            uniqueness: { scope: :detected_object_id }
  validates :translated_text, presence: true

  def language_name
    Lesson::SUPPORTED_LANGUAGES.fetch(language_code, language_code)
  end

  def saved?
    saved_word.present?
  end
end
