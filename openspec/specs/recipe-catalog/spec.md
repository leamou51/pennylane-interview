# recipe-catalog Specification

## Purpose

Populates the recipe database from the provided dataset and links each free-text ingredient line to a canonical ingredient, so that recipes can be compared with the user's ingredients.

## Requirements

### Requirement: Recipe import
The system SHALL import each recipe of the dataset with its title, prep time, cook time, total time (sum of both, or unknown when both are 0), rating, raw category (the dataset category as provided), author, image URL and raw ingredient lines in their original order.

#### Scenario: Imported recipe
- **WHEN** the import processes the recipe "Golden Sweet Cornbread"
- **THEN** the recipe exists in the database with a total time of 35 minutes, a rating of 4.74 and its 8 ingredient lines in dataset order

#### Scenario: Missing category
- **WHEN** a recipe has an empty category in the dataset
- **THEN** it is imported with no raw category

#### Scenario: Unknown time
- **WHEN** a recipe has a prep time and a cook time both equal to 0
- **THEN** it is imported with no total time (unknown), and its prep time and cook time are kept as 0

#### Scenario: No-cook recipe
- **WHEN** a recipe has a prep time of 10 and a cook time of 0
- **THEN** it is imported with a total time of 10 minutes

### Requirement: Idempotent import
The import SHALL be an explicit operation that can be run again without creating duplicate recipes or ingredient lines.

#### Scenario: Running the import twice
- **WHEN** the import is run twice on the same dataset
- **THEN** the number of recipes and ingredient lines in the database is the same as after the first import

### Requirement: Linking ingredient lines
Each raw ingredient line SHALL be linked to at most one canonical ingredient: the one whose name or alias is the longest term contained in the line, ignoring case and singular or plural form. A line with no match stays unlinked and keeps its raw text.

#### Scenario: Simple link
- **WHEN** the line "3 cloves garlic, minced" is imported
- **THEN** it is linked to the ingredient "garlic"

#### Scenario: Longest term wins
- **WHEN** the line "1 (8 ounce) package cream cheese, softened" is imported
- **THEN** it is linked to "cream cheese" and not to "cheese"

#### Scenario: Link through an alias
- **WHEN** the line "1 (.25 ounce) package active dry yeast" is imported and "active dry yeast" is an alias of "yeast"
- **THEN** it is linked to the ingredient "yeast"

#### Scenario: Plural
- **WHEN** the line "1 (14 ounce) can diced tomatoes" is imported
- **THEN** it is linked to the ingredient "tomato"

#### Scenario: Unrecognized line
- **WHEN** a line contains no name or alias from the vocabulary
- **THEN** it is imported with no linked ingredient and its raw text is kept

### Requirement: Coverage report
At the end of the import, the system SHALL display the share of ingredient lines linked to a canonical ingredient and the most frequent unlinked lines.

#### Scenario: Report displayed
- **WHEN** the import finishes
- **THEN** it displays the percentage of linked lines and the 50 most frequent unlinked lines with their occurrence counts
