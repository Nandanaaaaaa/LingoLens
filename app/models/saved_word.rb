class SavedWord < ApplicationRecord
  belongs_to :translation

  validates :translation_id, uniqueness: true
  validates :review_count, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  def mark_reviewed!
    update!(review_count: review_count + 1, last_reviewed_at: Time.current)
  end
end
