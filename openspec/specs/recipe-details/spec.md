# recipe-details Specification

## Purpose

Lets the user view a suggested recipe and know exactly, ingredient by ingredient, what they already have and what they would be missing.

## Requirements

### Requirement: Viewing a recipe
The system SHALL let the user view a recipe with its image, title, rating, raw category (unless missing), author, prep, cook and total times (total time unless unknown), and all its raw ingredient lines in their original order.

#### Scenario: Opening the details
- **WHEN** the user opens a recipe from the suggestions
- **THEN** the recipe details are shown with all ingredient lines in their original order

#### Scenario: Nonexistent recipe
- **WHEN** the details of a nonexistent recipe are requested
- **THEN** the system responds that the recipe was not found

#### Scenario: Back to suggestions
- **WHEN** the user leaves a recipe's details
- **THEN** they find the suggestions in the state they left them

### Requirement: Status of each ingredient line
Each ingredient line in the details SHALL carry a status computed from the user's list and the pantry basics switch: "have", "missing", "pantry" or "other" (line not linked to a canonical ingredient).

#### Scenario: Available ingredient
- **WHEN** the user has "egg" and the recipe contains the line "2 eggs"
- **THEN** the line "2 eggs" has the status "have"

#### Scenario: Missing ingredient
- **WHEN** the user does not have "spaghetti squash" and the recipe contains a line for it
- **THEN** that line has the status "missing"

#### Scenario: Pantry basic
- **WHEN** pantry basics are on and the recipe contains "½ teaspoon salt"
- **THEN** that line has the status "pantry"

#### Scenario: Pantry basics off
- **WHEN** pantry basics are off, the user does not have "salt" and the recipe contains "½ teaspoon salt"
- **THEN** that line has the status "missing"

#### Scenario: Unrecognized line
- **WHEN** a line is not linked to any canonical ingredient
- **THEN** it has the status "other"

### Requirement: Availability summary
The details SHALL show how many of the recipe's recognized non-basic ingredients the user has, out of the total number of recognized non-basic ingredients.

#### Scenario: Summary
- **WHEN** a recipe has 5 recognized non-basic ingredients and the user has 4 of them
- **THEN** the details show "4 of 5 in your kitchen"
