class DetectedObject < ApplicationRecord
  belongs_to :lesson
  has_many :translations, dependent: :destroy

  validates :label, presence: true
  validates :confidence, numericality: { greater_than_or_equal_to: 0.0, less_than_or_equal_to: 1.0 }
  validates :bbox_x, :bbox_y, :bbox_width, :bbox_height,
            numericality: { greater_than_or_equal_to: 0.0, less_than_or_equal_to: 1.0 }

  def confidence_percentage
    (confidence * 100).round(1)
  end

  def translation_for(language_code)
    translations.find { |translation| translation.language_code == language_code } ||
      translations.find_by(language_code: language_code)
  end
end
