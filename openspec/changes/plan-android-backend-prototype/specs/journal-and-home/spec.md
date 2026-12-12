# Journal, History, and Home

## Purpose

Show deliberately recorded consumption, keep results accessible across devices, and limit server photo storage.

## ADDED Requirements

### Requirement: Explicit journal save

The system SHALL create a consumption entry only when the user selects Tambahkan ke Jurnal and confirms consumption quantity. The entry SHALL record consumed time, meal type, portion, result version and source. The app SHALL retain a local copy and sync one entry per save action.

#### Scenario: Scan or ask without saving
- **WHEN** the user views a result, edits scan details, or asks the assistant and leaves without adding to the journal
- **THEN** journal history and consumption summaries do not gain an entry

#### Scenario: Disconnect after saving
- **WHEN** the device has saved the entry and delivery has yet to be confirmed
- **THEN** the app shows pending sync, makes the local entry available, and retries with the same save ID

### Requirement: Journal history and server photo deadline

The server SHALL retain journal entry data after photo expiry. Server photos and derivatives SHALL become inaccessible at the ten-day deadline from the save action and be deleted through independently scheduled cleanup. The app SHALL prefer a local photo, then active server media, then a placeholder asset.

#### Scenario: Expiry on the device with a local copy
- **WHEN** the server photo deadline passes and the device holds the local copy
- **THEN** the entry, local image, analysis detail and assistant action stay available
- **AND** expiry sync keeps the local photo and does not upload it again

#### Scenario: Open an old entry on another phone
- **WHEN** the same user opens an entry after expiry on a device without a local copy
- **THEN** journal history shows the placeholder and still provides nutrition results and assistant context

#### Scenario: Open a saved analysis from Home or History
- **WHEN** a user selects a recent entry or its analysis action in History
- **THEN** the app opens the full estimation view in read-only mode using the entry's saved revision
- **AND** if revision details are temporarily unavailable, the saved nutrient values stay visible

#### Scenario: Repeat a save or edit an entry
- **WHEN** the same save operation is retried or portion and timing are edited
- **THEN** the entry retains its original photo deadline

#### Scenario: Request early photo deletion
- **WHEN** the owner explicitly deletes the photo in data management
- **THEN** client and server remove the photo copies in scope, show a placeholder and retain the entry data
- **AND** synced devices remove their copies once they receive the change

### Requirement: Journal removal, undo, and permanent deletion

The system SHALL distinguish reversible removal from permanent deletion. Each operation SHALL update summary and assistant context.

#### Scenario: Undo removal
- **WHEN** the user removes a journal entry then selects Urungkan within the recovery period
- **THEN** the entry is restored once and counted once

#### Scenario: Permanently delete a result
- **WHEN** the user reviews the impact and confirms deletion of a saved result
- **THEN** the result, entries and dependent media are deleted according to the displayed scope
- **AND** other devices apply deletion on sync

### Requirement: Home summary

The system SHALL provide a current-day nutrition summary, seven-day energy trend and recent saved meals according to user settings. The summary SHALL count each entry once, use Asia/Jakarta business days, and distinguish unknown values.

#### Scenario: Reopen the app with a valid saved session
- **WHEN** the startup profile request accepts the saved session
- **THEN** Home fetches the account dashboard after startup, even if token rotation was unnecessary
- **AND** recent meal cards only show saved journal entries

#### Scenario: Only some days contain entries
- **WHEN** the journal contains entries for only part of the displayed period
- **THEN** the trend connects all seven daily points continuously across zero and unrecorded days while keeping unrecorded days labeled as unavailable
- **AND** the home screen attributes the summary to available records
- **AND** a measured zero is shown as zero while an unknown value remains visually and semantically distinct from measured zero
