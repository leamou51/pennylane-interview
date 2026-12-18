# ingredient-selection Specification

## Purpose

Lets the user quickly build the list of ingredients they have at home by picking them from the canonical vocabulary, and state whether they have the pantry basics.

## Requirements

### Requirement: Adding an ingredient through autocomplete
While the user types, the interface SHALL suggest the ingredients returned by the ingredient search; the user adds an ingredient to their list by selecting a suggestion. Only vocabulary ingredients can be added.

#### Scenario: Selecting a suggestion
- **WHEN** the user types "to" then selects "tomato"
- **THEN** "tomato" is added to their ingredient list and the input is cleared

#### Scenario: Ingredient already present
- **WHEN** the user selects an ingredient that is already in their list
- **THEN** the list is unchanged, with no duplicate

#### Scenario: Unknown ingredient
- **WHEN** the user types "durian" and the search returns nothing
- **THEN** the interface shows a message saying that no ingredient matches "durian", and nothing is added

### Requirement: Quick add
The interface SHALL offer a fixed list of common ingredients that can be added in one click; an ingredient already in the user's list is no longer offered.

#### Scenario: One-click add
- **WHEN** the user clicks the common ingredient "egg" in quick add
- **THEN** the ingredient is added to their list and disappears from quick add

### Requirement: Removing ingredients
The user SHALL be able to remove an ingredient from their list, or clear the whole list.

#### Scenario: Removing an ingredient
- **WHEN** the user removes "bacon" from their list
- **THEN** "bacon" no longer appears in the list and recipe suggestions are recomputed

#### Scenario: Clearing the list
- **WHEN** the user chooses to clear their list
- **THEN** the list is empty and no recipe suggestion is shown

### Requirement: Pantry basics
The interface SHALL offer an "I have the pantry basics" switch, on by default and accompanied by the list of what it covers. Its state is not persisted: it is on again every time the application loads.

#### Scenario: Default state
- **WHEN** the user opens the application
- **THEN** the pantry basics switch is on

#### Scenario: Not persisted
- **WHEN** the user turns the switch off then reloads the page
- **THEN** the switch is on again

### Requirement: At least one ingredient required
The interface SHALL require at least one ingredient in the list before showing recipe suggestions.

#### Scenario: First visit
- **WHEN** the user has not added any ingredient yet
- **THEN** no recipe is shown and the interface invites them to add at least one ingredient
