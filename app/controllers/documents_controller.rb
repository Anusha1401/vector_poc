class DocumentsController < ApplicationController
  SVC      = EmbeddingService.new
  PER_PAGE = 5

  # GET /documents?query=text&page=1
  def index
    @query = params[:query].presence
    @page  = [params.fetch(:page, 1).to_i, 1].max
    all    = Document.order(:created_at)

    if @query
      qvec        = SVC.embed(@query)
      all_results = SVC.nearest_neighbors(qvec, all, k: all.count)
      @total_pages = [(all_results.length / PER_PAGE.to_f).ceil, 1].max
      @page        = @page.clamp(1, @total_pages)
      @rows        = all_results.slice((@page - 1) * PER_PAGE, PER_PAGE) || []
      @mode        = :search
      @vector_points = build_vector_points(@rows.map { |r| r[:doc] },
                                           query_vec: qvec, query_text: @query)
    else
      @total_pages = [(all.count / PER_PAGE.to_f).ceil, 1].max
      @page        = @page.clamp(1, @total_pages)
      page_docs    = all.offset((@page - 1) * PER_PAGE).limit(PER_PAGE)
      @rows        = page_docs.map { |d| { doc: d, score: nil } }
      @mode        = :browse
      @vector_points = build_vector_points(@rows.map { |r| r[:doc] })
    end
  end

  # GET /documents/:id
  def show
    @document  = Document.find(params[:id])
    @neighbors = SVC.nearest_neighbors(
      @document.embedding_array,
      Document.order(:created_at),
      k: 5,
      exclude_id: @document.id
    )
  end

  # GET /documents/new
  def new
    @document = Document.new
  end

  # POST /documents
  def create
    @document           = Document.new(content: params.dig(:document, :content)&.strip)
    @document.embedding = SVC.embed(@document.content.to_s).to_json

    if @document.save
      redirect_to documents_path, notice: "Added — #{EmbeddingService::DIMENSIONS}-dim embedding generated."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def build_vector_points(docs, query_vec: nil, query_text: nil)
    eligible = docs.select { |d| d.embedding_array.length > 1 }
    all_vecs = eligible.map(&:embedding_array)
    all_vecs << query_vec if query_vec
    return [] if all_vecs.length < 2

    coords = PcaService.reduce(all_vecs)
    xs     = coords.map { |c| c[0] }
    ys     = coords.map { |c| c[1] }
    x_span = [(xs.max - xs.min), 1e-9].max
    y_span = [(ys.max - ys.min), 1e-9].max

    normalize = ->(c) { [((c[0] - xs.min) / x_span * 2 - 1).round(4),
                         ((c[1] - ys.min) / y_span * 2 - 1).round(4)] }

    points = eligible.each_with_index.map do |doc, i|
      nx, ny = normalize.call(coords[i])
      { id: doc.id, label: "v#{(@page - 1) * PER_PAGE + i + 1}",
        sentence: doc.content, x: nx, y: ny, is_query: false }
    end

    if query_vec
      nx, ny = normalize.call(coords.last)
      points << { id: nil, label: "Q", sentence: query_text,
                  x: nx, y: ny, is_query: true }
    end

    points
  end
end
