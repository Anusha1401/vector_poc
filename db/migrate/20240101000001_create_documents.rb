class CreateDocuments < ActiveRecord::Migration[7.1]
  def change
    create_table :documents do |t|
      t.text :content,   null: false
      t.text :embedding             # JSON array of DIMENSIONS floats
      t.timestamps
    end
    add_index :documents, :content, unique: true, length: 255
  end
end
