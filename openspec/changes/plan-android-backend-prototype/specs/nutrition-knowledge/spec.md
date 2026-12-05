# Nutrition Knowledge and Evaluation

## Purpose

Provide traceable nutrition references and improve quality through reviewed corrections and evaluation examples.

## ADDED Requirements

### Requirement: Reviewed document import

The system SHALL offer internal PDF intake, extraction and review. Metadata SHALL track publisher, version, page and state. Reviewed explanatory text can enter retrieval, and verified composition data can publish to the structured catalog.

#### Scenario: Unreviewed PDF or extraction failure
- **WHEN** the PDF has yet to be reviewed or a page cannot be read reliably
- **THEN** the material stays in review and is excluded from active sources

#### Scenario: Replace or revoke a source
- **WHEN** a reviewer replaces the active source or marks guidance as revoked
- **THEN** new responses refer to the applicable version and do not present revoked content as current
- **AND** the source version for saved results remains traceable

### Requirement: Catalog data versions and provenance

Each nutrition record SHALL retain food identity, condition or preparation, nutrient, unit, weight or serving basis, and source version. The system SHALL support review of new versions before they inform new results.

#### Scenario: Similarly named raw and cooked foods
- **WHEN** similarly named raw and cooked foods are present in the catalog
- **THEN** calculation and comparison distinguish their versions, condition and basis

### Requirement: Governed evaluation and reuse

The system SHALL keep model candidate provenance, corrections, verified sources and pipeline versions distinct. Cross-account evaluation or training SHALL follow approved purposes and processing basis, and media retention SHALL still apply.

#### Scenario: Correct model candidates
- **WHEN** the user changes a detected value or food identity
- **THEN** the candidate and correction can be measured independently with their review states
- **AND** a raw guess is not automatically published as catalog or RAG fact

#### Scenario: Assemble an evaluation set
- **WHEN** the team selects suitable examples for evaluation or development
- **THEN** examples are minimized, traceable and permitted by policy, and can be separated from tuning examples
- **AND** journal photos that reach expiry do not get copied back into evaluation collections
