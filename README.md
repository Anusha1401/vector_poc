# Vector DB POC

A minimal Ruby on Rails proof-of-concept that demonstrates how vector embeddings work — from storing sentences as high-dimensional number arrays, to searching them by meaning using cosine similarity, to visualising the entire vector space in a 2D graph.

---

## What it does

| Feature | Details |
|---|---|
| **Store** | Every sentence is converted into a vector of numbers and saved in SQLite |
| **Search** | Type any query — its embedding is compared against every stored vector and results are ranked by similarity |
| **Visualise** | A PCA-reduced 2D graph shows all vectors as arrows. Your search query appears as a red dashed arrow so you can see how close it sits to each result |
| **Paginate** | 5 documents per page; the graph updates to show only the current page's vectors |
| **Inspect** | Click any document to see its full embedding, top active dimensions, and nearest neighbours |

---

## Screenshots

### Search
<img src="screenshots/search.png" width="480" alt="Search" />

### Results ranked by cosine similarity
<img src="screenshots/results.png" width="480" alt="Results" />

### 2D Vector space graph
<img src="screenshots/graph.png" width="480" alt="Graph" />

---

## Prerequisites

| Requirement | Version | Purpose |
|---|---|---|
| **Ruby** | >= 3.1 | Runtime |
| **Bundler** | >= 2.3 | Gem management |
| **SQLite3** | >= 3.x | Database (comes with macOS) |
| **Ollama** | Latest | Runs the embedding model locally |
| **nomic-embed-text** | via Ollama | Converts text → 768-dim vectors |

### Install Ollama and the embedding model

```bash
# Install Ollama (macOS)
brew install ollama

# Pull the embedding model (~274 MB, one-time download)
ollama pull nomic-embed-text

# Start the Ollama server (keep this running in a separate terminal)
ollama serve
```

Verify it works:

```bash
curl http://localhost:11434/api/embeddings \
  -d '{"model": "nomic-embed-text", "prompt": "hello world"}'
# Should return a JSON object with a long array of floats
```

---

## Setup

```bash
# 1. Clone / navigate to the project
cd vector_poc

# 2. Install gems
bundle install

# 3. Create the database and run migrations
bundle exec rake db:create db:migrate

# 4. Seed with 16 example sentences (requires Ollama to be running)
bundle exec rake db:seed

# 5. Start the server
bundle exec puma -p 3000
```

Open [http://localhost:3000](http://localhost:3000)

---

## Project structure

This project intentionally avoids the full Rails MVC boilerplate. It uses a **Service Object** pattern instead:

```
vector_poc/
├── app/
│   ├── controllers/
│   │   └── documents_controller.rb   # thin — delegates to services
│   ├── models/
│   │   └── document.rb               # thin ActiveRecord model, no business logic
│   ├── services/
│   │   ├── embedding_service.rb      # calls Ollama, computes cosine similarity
│   │   └── pca_service.rb            # reduces N-dim vectors to 2D for the graph
│   └── views/documents/
│       ├── index.html.erb            # browse + search + 2D graph
│       ├── show.html.erb             # full embedding + neighbours
│       └── new.html.erb              # add a sentence
├── db/
│   ├── migrate/                      # schema history
│   └── seeds.rb                      # 16 example sentences across 4 topics
└── config/
    └── routes.rb                     # resources :documents
```

---

## How embeddings work

When you call `embed("Soccer is a sport")` the text is sent to the **nomic-embed-text** model running locally in Ollama. The model — trained on billions of sentences — returns an array of **768 floating-point numbers**:

```
"Soccer is a sport"  →  [0.21, -0.54, 0.88, 0.03, -0.12, ...]  (768 numbers)
"Basketball game"    →  [0.19, -0.51, 0.85, 0.01, -0.10, ...]  (768 numbers)
"Sushi recipe"       →  [-0.60, 0.33, -0.22, 0.71,  0.44, ...]  (768 numbers)
```

The first two arrays look similar because the model learned that soccer and basketball appear in similar contexts. Sushi is different because it appears in completely different contexts.

These arrays are stored as JSON in SQLite alongside the original sentence.

---

## Cosine similarity explained

Cosine similarity measures the **angle** between two vectors. Think of each vector as an arrow pointing in some direction in 768-dimensional space. Two arrows pointing in nearly the same direction = high similarity. Two arrows pointing in opposite directions = low similarity.

```
                  ↑
    soccer  ●  ● basketball        ← arrows point in a similar direction
                  │ ● sports (query)
    ──────────────┼──────────────→
                  │
             sushi ●              ← arrow points in a very different direction
```

The formula:

```
cosine_similarity(A, B) = (A · B) / (|A| × |B|)
```

Since our vectors are L2-normalised (magnitude = 1), this simplifies to just the dot product: `A · B`.

### What the percentage means

| Score | Meaning | Example |
|---|---|---|
| **90–100%** | Near-identical meaning | "soccer" vs "football" |
| **60–89%** | Strongly related | "sports" vs "basketball game" |
| **30–59%** | Loosely related | "sports" vs "outdoor activity" |
| **10–29%** | Weak or coincidental overlap | "sports" vs "cooking" |
| **0–9%** | Unrelated | "sports" vs "quantum physics" |

### Why our hashing trick failed

Before integrating Ollama, this project used a **hashing trick** — each word was mapped to a random bucket (dimension) via MD5. This broke in two ways:

1. **No stemming awareness** — `"sport"` and `"sports"` hashed to completely different buckets, so "soccer" (which contains "sport") scored 0% against a query of "sports"
2. **Hash collisions** — unrelated words like `"asia"` and `"fish"` accidentally landed in the same bucket as `"sports"`, giving Sushi a false 51% similarity score

Real embeddings from a trained model have neither problem — the model already knows that sport/sports/sporting are the same concept, and that soccer is a sport.

---

## Using the Rails console

```bash
bundle exec rails console
```

```ruby
# Count documents
Document.count

# View a document and its embedding
doc = Document.first
doc.content
doc.embedding_array.first(10)   # first 10 of 768 dimensions
doc.dimensions                  # 768

# Compute similarity between two documents
svc = EmbeddingService.new
d1 = Document.first
d2 = Document.second
svc.cosine_similarity(d1.embedding_array, d2.embedding_array)
# => 0.87 (example)

# Find the 3 most similar documents to a given one
svc.nearest_neighbors(d1.embedding_array, Document.all, k: 3, exclude_id: d1.id)
   .map { |r| [r[:score].round(3), r[:doc].content] }

# Embed any new text on the fly
vec = svc.embed("machine learning algorithms")
svc.nearest_neighbors(vec, Document.all, k: 5)
   .map { |r| ["#{(r[:score] * 100).round(1)}%", r[:doc].content] }
```

---

## Seeded data

The seed file populates 16 sentences across four topics so that similarity search produces meaningful clusters:

| Topic | Example sentence |
|---|---|
| AI / ML | "Neural networks learn patterns from large datasets through iterative weight optimisation" |
| Nature | "The Amazon rainforest generates roughly twenty percent of the world's oxygen supply" |
| Food | "Italian pasta is traditionally made from durum wheat semolina mixed with water or eggs" |
| Sports | "Soccer known as association football is the most widely played and watched sport on Earth" |

When you search for "machine learning", the AI/ML sentences should cluster near the top. When you search "sport", the sports sentences should rank highest — and their arrows on the 2D graph should point in a similar direction to your red query arrow.

---

## Tech stack

| Layer | Technology |
|---|---|
| Web framework | Ruby on Rails 7.2 (minimal — no asset pipeline, no mailers, no cable) |
| Database | SQLite3 (vectors stored as JSON arrays in a TEXT column) |
| Embedding model | nomic-embed-text via Ollama (768 dimensions, runs locally) |
| Dimensionality reduction | PCA via power iteration (custom Ruby implementation) |
| Styling | Tailwind CSS (CDN) |
| Vector graph | Inline SVG generated server-side |
