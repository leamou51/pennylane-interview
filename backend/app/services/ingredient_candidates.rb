class IngredientCandidates
  Candidate = Data.define(:name, :count, :examples)

  EXAMPLES_PER_CANDIDATE = 3

  attr_reader :line_count, :candidates

  def initialize(lines)
    @line_count = lines.size
    @candidates = build(lines)
  end

  def coverage(top)
    return 0.0 if line_count.zero?

    candidates.first(top).sum(&:count).fdiv(line_count)
  end

  private

  def build(lines)
    lines_by_name = lines.group_by { |line| IngredientLineCleaner.call(line) }
    lines_by_name.delete(nil)

    candidates = lines_by_name.map do |name, raw_lines|
      examples = raw_lines.tally.sort_by { |line, count| [ -count, line ] }.first(EXAMPLES_PER_CANDIDATE).map(&:first)
      Candidate.new(name:, count: raw_lines.size, examples:)
    end
    candidates.sort_by { |candidate| [ -candidate.count, candidate.name ] }
  end
end
