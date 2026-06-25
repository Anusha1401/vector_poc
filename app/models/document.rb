class Document < ApplicationRecord
  validates :content, presence: true, uniqueness: { case_sensitive: false }

  def embedding_array
    embedding.present? ? JSON.parse(embedding) : []
  end

  def dimensions
    embedding_array.length
  end
end
