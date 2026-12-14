class CreateDetectedObjects < ActiveRecord::Migration[8.1]
  def change
    create_table :detected_objects do |t|
      t.references :lesson, null: false, foreign_key: true
      t.string :label, null: false
      t.float :confidence, null: false
      t.float :bbox_x, null: false
      t.float :bbox_y, null: false
      t.float :bbox_width, null: false
      t.float :bbox_height, null: false

      t.timestamps
    end
  end
end
