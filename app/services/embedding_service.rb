require 'net/http'
require 'json'

# Generates embeddings using a local Ollama model (nomic-embed-text).
# Ollama runs on your machine — no API key, no data sent anywhere.
#
# Setup:
#   brew install ollama
#   ollama pull nomic-embed-text
#   ollama serve
#
class EmbeddingService
  OLLAMA_URL = 'http://localhost:11434/api/embeddings'
  MODEL      = 'nomic-embed-text'
  DIMENSIONS = 768  # nomic-embed-text output size

  def embed(text)
    uri  = URI(OLLAMA_URL)
    body = { model: MODEL, prompt: text.to_s.strip }.to_json
    res  = Net::HTTP.post(uri, body, 'Content-Type' => 'application/json')

    raise "Ollama error: #{res.body}" unless res.is_a?(Net::HTTPSuccess)

    JSON.parse(res.body)['embedding']
  end

  def cosine_similarity(v1, v2)
    return 0.0 if v1.nil? || v2.nil? || v1.empty? || v2.empty?
    return 0.0 if v1.length != v2.length  # stale embeddings from old model

    dot  = v1.zip(v2).sum { |a, b| (a || 0.0) * (b || 0.0) }
    mag1 = Math.sqrt(v1.sum { |v| (v || 0.0)**2 })
    mag2 = Math.sqrt(v2.sum { |v| (v || 0.0)**2 })
    return 0.0 if mag1.zero? || mag2.zero?
    (dot / (mag1 * mag2)).clamp(-1.0, 1.0)
  end

  def nearest_neighbors(query_vec, docs, k: 5, exclude_id: nil)
    docs
      .reject  { |d| d.id == exclude_id }
      .map     { |d| { doc: d, score: cosine_similarity(query_vec, d.embedding_array) } }
      .sort_by { |r| -r[:score] }
      .first(k)
  end
end
