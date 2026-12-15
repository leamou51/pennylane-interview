class IngredientCandidates
  Candidate = Data.define(:name, :count, :examples)

  EXAMPLES_PER_CANDIDATE = 3

  attr_reader :line_count, :candidates

  def self.from_lines(lines)
    lines_by_name = lines.group_by { |line| IngredientLineCleaner.call(line) }
    lines_by_name.delete(nil)

    candidates = lines_by_name.map do |name, raw_lines|
      examples = raw_lines.tally.sort_by { |line, count| [ -count, line ] }.first(EXAMPLES_PER_CANDIDATE).map(&:first)
      Candidate.new(name:, count: raw_lines.size, examples:)
    end
    new(line_count: lines.size, candidates: candidates.sort_by { |candidate| [ -candidate.count, candidate.name ] })
  end

  def initialize(line_count:, candidates:)
    @line_count = line_count
    @candidates = candidates
  end

  def coverage(top)
    return 0.0 if line_count.zero?

    candidates.first(top).sum(&:count).fdiv(line_count)
  end
end
