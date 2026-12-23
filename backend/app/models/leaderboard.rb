# One page of the public ranking. Only visible players' nicknames, scores and
# ranks leave this class.
class Leaderboard
  PAGE_SIZE = 10

  def initialize(page)
    @page = page
  end

  def as_json(*)
    {
      page: @page,
      total_pages: [ players.count.fdiv(PAGE_SIZE).ceil, 1 ].max,
      entries: entries
    }
  end

  private

  def players
    User.where(leaderboard_visible: true)
  end

  # Highest score first; equal scores keep a stable order by account age.
  def entries
    offset = (@page - 1) * PAGE_SIZE
    rows = players.order(total_score: :desc, id: :asc).offset(offset).limit(PAGE_SIZE).pluck(:nickname, :total_score)
    rows.map.with_index(offset + 1) do |(nickname, total_score), rank|
      { rank: rank, nickname: nickname, total_score: total_score.to_s }
    end
  end
end
