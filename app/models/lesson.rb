class Lesson < ApplicationRecord
  SUPPORTED_LANGUAGES = {
    "ja" => "Japanese",
    "en" => "English",
    "ml" => "Malayalam",
    "zh" => "Chinese",
    "pt" => "Portuguese",
    "ru" => "Russian",
    "or" => "Odia"
  }.freeze

  ALLOWED_IMAGE_TYPES = %w[image/jpeg image/png image/webp].freeze
  MAX_IMAGE_SIZE = 10.megabytes

  has_one_attached :image
  has_many :detected_objects, dependent: :destroy
  has_many :translations, through: :detected_objects

  enum :status, {
    pending: "pending",
    processing: "processing",
    completed: "completed",
    failed: "failed"
  }, default: :pending, validate: true

  validates :target_language, presence: true, inclusion: { in: SUPPORTED_LANGUAGES.keys }
  validate :acceptable_image

  # Returns [name, code] pairs formatted for Rails form select helpers.
  def self.language_options
    SUPPORTED_LANGUAGES.map { |code, name| [ name, code ] }
  end

  def target_language_name
    SUPPORTED_LANGUAGES.fetch(target_language, target_language)
  end

  private

  def acceptable_image
    unless image.attached?
      errors.add(:image, "must be attached")
      return
    end

    unless ALLOWED_IMAGE_TYPES.include?(image.blob.content_type)
      errors.add(:image, "must be a JPEG, PNG, or WebP image")
    end

    if image.blob.byte_size > MAX_IMAGE_SIZE
      errors.add(:image, "must be smaller than 10 MB")
    end
  end
end
