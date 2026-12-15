class IngredientLineCleaner
  UNITS = %w[
    teaspoon teaspoons tsp tablespoon tablespoons tbsp tbs cup cups ounce ounces oz
    fluid pound pounds lb lbs gram grams g kilogram kilograms kg milliliter milliliters ml
    liter liters l pint pints quart quarts gallon gallons
    package packages pkg can cans jar jars bottle bottles container containers
    envelope envelopes box boxes bag bags carton cartons packet packets tub tubs
    pinch pinches dash dashes drop drops clove cloves slice slices stalk stalks
    sprig sprigs bunch bunches head heads piece pieces inch inches loaf loaves
    sheet sheets handful handfuls scoop scoops stick sticks fillet fillets
  ].to_set.freeze

  DESCRIPTORS = %w[
    chopped diced minced sliced shredded grated crushed peeled seeded cored cubed
    julienned mashed melted softened beaten whisked sifted packed halved halves quartered
    trimmed drained rinsed divided optional skinless boneless pitted sharp
    large medium small jumbo thick thin
    finely coarsely roughly thinly thickly lightly freshly firmly fully
    cooked uncooked frozen thawed warm cold chilled toasted
    torn cut separated leftover
  ].to_set.freeze

  IGNORED_WORDS = %w[a an the of such as plus more about into at to room temperature taste needed desired].to_set.freeze

  TRUNCATING_WORDS = %w[or for].to_set.freeze

  UNCHANGED_WORDS = %w[molasses brussels].to_set.freeze

  SINGULAR_OVERRIDES = {
    "leaves" => "leaf",
    "olives" => "olive",
    "cloves" => "clove",
    "chilies" => "chili"
  }.freeze

  def self.call(line)
    new.call(line)
  end

  def self.singularize(word)
    return word if !word.end_with?("s") || UNCHANGED_WORDS.include?(word) || word.end_with?("us", "ss")

    SINGULAR_OVERRIDES.fetch(word) { word.singularize }
  end

  def call(line)
    text = ActiveSupport::Inflector.transliterate(line.downcase.delete("®™©"))
    text = text.gsub(/\bextra[\s-]large\b/, "large")
    text = remove_parentheses(text)

    text.split(",").lazy.map { |segment| clean_segment(segment) }.find(&:present?)
  end

  private

  def remove_parentheses(text)
    text = text.gsub(/\([^()]*\)/, " ") while text.match?(/\([^()]*\)/)
    text.delete("()")
  end

  def clean_segment(segment)
    words = segment.tr("-", " ").gsub(/[^a-z\s]/, " ").split
    words = words.drop_while { |word| UNITS.include?(word) || DESCRIPTORS.include?(word) || word == "or" }
    words = words.take_while { |word| !TRUNCATING_WORDS.include?(word) }
    words = words.reject { |word| DESCRIPTORS.include?(word) || IGNORED_WORDS.include?(word) }
    words.map { |word| self.class.singularize(word) }.join(" ")
  end
end
