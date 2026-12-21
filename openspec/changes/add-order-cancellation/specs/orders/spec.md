## ADDED Requirements
### Requirement: Order cancellation
The system SHALL cancel an order only while it is accepted.

#### Scenario: Accepted order can be cancelled
- **WHEN** an operator cancels an accepted order
- **THEN** its status becomes cancelled

#### Scenario: Fulfilled order cannot be cancelled
- **WHEN** an operator cancels a fulfilled order
- **THEN** the transition is refused
