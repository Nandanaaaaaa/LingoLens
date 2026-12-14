class CreateTranslations < ActiveRecord::Migration[8.1]
  def change
    create_table :translations do |t|
      t.references :detected_object, null: false, foreign_key: true
      t.string :language_code, null: false
      t.string :translated_text, null: false
      t.string :transliteration

      t.timestamps
    end

    add_index :translations, [ :detected_object_id, :language_code ], unique: true
  end
end
