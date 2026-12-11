# Nutrition Assistant

## Purpose

Provide structured education and comparison using sources and relevant user context.

## ADDED Requirements

### Requirement: Consultation and comparison

The assistant SHALL offer consultation and comparison modes, accept messages and attachments gated by the scan flow, and continue from a message, scan result or journal entry accessible to the user.

#### Scenario: Ask from an entry with expired server media
- **WHEN** an owner selects Tanya AI from an entry after photo expiry
- **THEN** the assistant can use the selected result version and consumption details without uploading the photo again

#### Scenario: Compare foods
- **WHEN** the user requests a comparison
- **THEN** the response shows a table of comparable units and bases or explains why they cannot be aligned

#### Scenario: Compare two photos of the same kind
- **WHEN** the user selects two locally accepted meal photos or two locally accepted packaged-product photos and taps Kirim
- **THEN** the app uses comparison mode and the server checks both temporary media references against the current account before vision inference
- **AND** the app keeps the first photo local until the user sends a matching pair

#### Scenario: Attach different kinds of photos
- **WHEN** the second selection is a different kind from the first
- **THEN** the app keeps the first photo, asks for another photo of the same kind, and withholds upload

#### Scenario: Ask for a public recipe or menu idea
- **WHEN** a consultation needs public food information
- **THEN** the assistant may search using generic food terms and tailor the answer to relevant preferences and supported journal patterns
- **AND** the search excludes personal profile, journal data and images, and appears as a separate source from curated nutrition guidance

#### Scenario: Provider failure
- **WHEN** the provider fails or its response is unusable
- **THEN** the app preserves the message, offers a safe retry, and withholds unvalidated content from the final result

### Requirement: Evidence-based personalization

The assistant SHALL use context relevant to the question. It SHALL account for explicit preferences and current requests alongside well-supported journal patterns. It SHALL request confirmation before adding a durable preference inferred solely from conversation to the profile.

#### Scenario: Recent sweet snack pattern
- **WHEN** the user asks for snack ideas and recent records provide sufficient evidence of repeated sweet choices
- **THEN** the assistant can suggest relevant options and attribute the context to available records

#### Scenario: Sparse records or a different current request
- **WHEN** there is insufficient pattern evidence or the user requests something else
- **THEN** the assistant asks about preferences or follows the current request without claiming an unsupported pattern

#### Scenario: Temporary preference
- **WHEN** the user says they want something sweet today
- **THEN** the assistant may use it in the current conversation and saves a long-term preference only with confirmation

### Requirement: Verified responses and action control

The assistant SHALL use system-provided figures and citations, communicate uncertainty, and stay within nutrition education. Retrieval SHALL be scoped to the authorized account. Model responses SHALL have no direct journal mutation authority.

#### Scenario: Known allergen or unknown ingredients
- **WHEN** a food contains a recorded allergen or its ingredients are uncertain
- **THEN** the system filters known conflicts and explains limitations of unknown ingredients

#### Scenario: Unsupported figures or citations
- **WHEN** a model returns data inconsistent with calculation or authorized retrieval
- **THEN** the system removes or replaces the unsupported portion before displaying it, or returns a recoverable state

#### Scenario: Attempted unauthorized action
- **WHEN** a message, OCR text, attachment or model output requests another account's data or a journal mutation
- **THEN** the backend rejects that action and changes remain subject to authorized explicit user actions
