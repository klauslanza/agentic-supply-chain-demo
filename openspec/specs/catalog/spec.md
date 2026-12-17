# catalog Specification

## Purpose
The catalog lists the wholesale offers and tells the other contexts which offers can be ordered right now.

## Requirements
### Requirement: Orderable offers
The catalog SHALL report an offer as orderable only when the offer exists and is active.

#### Scenario: Active offer is orderable
- **WHEN** another context asks whether an active offer is orderable
- **THEN** the catalog answers yes

#### Scenario: Retired offer is not orderable
- **WHEN** another context asks whether a retired offer is orderable
- **THEN** the catalog answers no

#### Scenario: Unknown offer is not orderable
- **WHEN** another context asks about an offer that does not exist
- **THEN** the catalog answers no
