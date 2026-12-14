class CreateLessons < ActiveRecord::Migration[8.1]
  def change
    create_table :lessons do |t|
      t.string :target_language
      t.string :status

      t.timestamps
    end
  end
end
