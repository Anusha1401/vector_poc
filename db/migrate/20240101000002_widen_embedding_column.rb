class WidenEmbeddingColumn < ActiveRecord::Migration[7.1]
  # embedding column is TEXT (JSON), so no schema change needed.
  # This migration just documents the dimension change: 256 → 768 (nomic-embed-text).
  def change
  end
end
