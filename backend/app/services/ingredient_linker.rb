class IngredientLinker
  def self.from_terms(terms)
    values_by_words = {}
    terms.each do |term, value|
      words = IngredientText.normalize(term)
      raise ArgumentError, "#{term.inspect} has no words" if words.empty?
      if values_by_words.key?(words) && values_by_words[words] != value
        raise ArgumentError, "#{term.inspect} is already linked to #{values_by_words[words].inspect}"
      end

      values_by_words[words] = value
    end
    new(values_by_words)
  end

  def initialize(values_by_words)
    @values_by_words = values_by_words
    @longest_term = values_by_words.keys.map(&:size).max || 0
  end

  def call(line)
    words = IngredientText.normalize(line)
    [ @longest_term, words.size ].min.downto(1) do |length|
      words.each_cons(length) do |slice|
        return @values_by_words[slice] if @values_by_words.key?(slice)
      end
    end
    nil
  end
end
