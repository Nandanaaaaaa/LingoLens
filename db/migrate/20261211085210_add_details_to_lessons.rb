class AddDetailsToLessons < ActiveRecord::Migration[8.1]
  def change
    add_column :lessons, :error_message, :text
    change_column_default :lessons, :status, from: nil, to: "pending"
    change_column_null :lessons, :status, false, "pending"
    change_column_null :lessons, :target_language, false, "en"
    add_index :lessons, :status
  end
end
