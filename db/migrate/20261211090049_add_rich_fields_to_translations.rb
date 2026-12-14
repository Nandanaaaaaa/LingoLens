class AddRichFieldsToTranslations < ActiveRecord::Migration[8.1]
  def change
    add_column :translations, :meaning, :text
    add_column :translations, :ipa, :string
    add_column :translations, :example_sentence, :text
    add_column :translations, :example_translation, :text
  end
end
