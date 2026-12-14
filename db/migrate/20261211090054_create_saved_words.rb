class CreateSavedWords < ActiveRecord::Migration[8.1]
  def change
    create_table :saved_words do |t|
      t.references :translation, null: false, foreign_key: true, index: { unique: true }
      t.text :notes
      t.integer :review_count, null: false, default: 0
      t.datetime :last_reviewed_at

      t.timestamps
    end
  end
end
