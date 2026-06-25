# Reduces high-dimensional vectors to 2D via PCA (power iteration).
# Used purely for visualization — not for similarity search.
class PcaService
  def self.reduce(vectors)
    return [] if vectors.empty?
    return vectors.map { [0.0, 0.0] } if vectors.length == 1

    n    = vectors.length
    d    = vectors.first.length
    means = Array.new(d) { |j| vectors.sum { |v| v[j] } / n.to_f }

    centered = vectors.map { |v| v.each_with_index.map { |x, j| x - means[j] } }

    pc1      = dominant_eigenvector(centered)
    deflated = centered.map { |v| deflate(v, pc1) }
    pc2      = dominant_eigenvector(deflated)

    vectors.map do |v|
      cv = v.each_with_index.map { |x, j| x - means[j] }
      [dot(cv, pc1).round(6), dot(cv, pc2).round(6)]
    end
  end

  class << self
    private

    def dominant_eigenvector(vecs, iterations: 60)
      d = vecs.first.length
      # Deterministic init so the graph doesn't shift on every page load
      v = normalize(Array.new(d) { |i| Math.sin(i + 1) })

      iterations.times do
        scores = vecs.map { |row| dot(row, v) }
        new_v  = Array.new(d, 0.0)
        vecs.each_with_index { |row, i| row.each_with_index { |x, j| new_v[j] += scores[i] * x } }
        v = normalize(new_v)
      end
      v
    end

    def deflate(v, pc)
      p = dot(v, pc)
      v.zip(pc).map { |x, c| x - p * c }
    end

    def dot(a, b) = a.zip(b).sum { |x, y| x * y }

    def normalize(v)
      mag = Math.sqrt(v.sum { |x| x**2 })
      mag.zero? ? v : v.map { |x| x / mag }
    end
  end
end
