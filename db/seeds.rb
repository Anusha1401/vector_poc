$LOAD_PATH.unshift File.join(__dir__, '..', 'app', 'services')
require 'digest'
require_relative '../app/services/embedding_service'

svc = EmbeddingService.new

sentences = {
  "AI / Machine Learning" => [
    "Neural networks learn patterns from large datasets through iterative weight optimization",
    "Transformer models use self-attention mechanisms to process sequential text efficiently",
    "Gradient descent minimizes a loss function by nudging parameters in the steepest downhill direction",
    "Vector embeddings map words and sentences to points in high-dimensional geometric space",
  ],
  "Nature / Science" => [
    "The Amazon rainforest generates roughly twenty percent of the world's oxygen supply",
    "Ocean thermohaline circulation acts as a global conveyor belt that regulates Earth's climate",
    "Photosynthesis converts sunlight and carbon dioxide into glucose releasing oxygen as a byproduct",
    "CRISPR-Cas9 allows scientists to edit DNA sequences with unprecedented precision and speed",
  ],
  "Food & Culture" => [
    "Italian pasta is traditionally made from durum wheat semolina mixed with water or eggs",
    "Sushi originated in Southeast Asia as a fish preservation method using fermented rice",
    "Dark chocolate contains flavonoids linked to improved cardiovascular and cognitive health",
    "Fermentation is one of humanity's oldest food preservation techniques used across every culture",
  ],
  "Sports & History" => [
    "Basketball was invented in December 1891 by Canadian educator James Naismith in Springfield Massachusetts",
    "The modern Olympic Games were revived in Athens in 1896 inspired by ancient Greek tradition",
    "Soccer known as association football is the most widely played and watched sport on Earth",
    "The Tour de France is a gruelling three-week cycling race covering roughly 3500 kilometres",
  ],
}

Document.destroy_all
puts "\nSeeding #{sentences.values.flatten.count} documents...\n\n"

sentences.each do |category, texts|
  puts "  [#{category}]"
  texts.each do |text|
    vec = svc.embed(text)
    Document.create!(content: text, embedding: vec.to_json)
    puts "    #{text[0..70]}#{'...' if text.length > 70}"
  end
end

puts "\nDone — #{Document.count} documents stored with #{EmbeddingService::DIMENSIONS}-dimensional embeddings."
