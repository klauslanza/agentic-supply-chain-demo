# orders Specification

## Purpose
Wholesale orders placed by operators: which orders are accepted and how an accepted order moves to fulfilment.

## Requirements
### Requirement: Order acceptance
The system SHALL accept an order only when the catalog reports its offer as orderable.

#### Scenario: Order for an active offer is accepted
- **WHEN** an operator places an order for an active offer
- **THEN** the order is accepted

#### Scenario: Order for a retired offer is rejected
- **WHEN** an operator places an order for a retired offer
- **THEN** the order is rejected

### Requirement: Order fulfilment
The system SHALL fulfil only orders that are accepted.

#### Scenario: Accepted order is fulfilled
- **WHEN** an accepted order is fulfilled
- **THEN** its status becomes fulfilled

#### Scenario: Fulfilled order cannot be fulfilled again
- **WHEN** a fulfilled order is fulfilled again
- **THEN** the transition is refused
