# Account and Profile

## Purpose

Control Android access, legal consent, user preferences and account data.

## ADDED Requirements

### Requirement: Registration and sessions

The system SHALL provide email and password registration with a six-digit OTP delivered to the registration address. Google signup and sign-in on Android SHALL use the native account picker. Core features SHALL require a user session. Registration SHALL record accepted legal document versions for both paths.

#### Scenario: Activate an email account
- **WHEN** the user registers and supplies the valid OTP sent to the registration address
- **THEN** the system activates the account, issues a session and opens onboarding

#### Scenario: Change address or resend a code
- **WHEN** the user changes the address or successfully requests a replacement after the cooldown
- **THEN** the system invalidates the old code, shows the destination and resend availability, and rejects expired codes or attempts beyond the limit

#### Scenario: Choose a password during registration
- **WHEN** the user submits a password outside the configured length limits or matching the reviewed compromised-password list
- **THEN** the system rejects the request without creating a pending registration or sending an OTP
- **AND** a compromised-password match asks the user to choose a different password without returning the submitted password

#### Scenario: Verify Google identity
- **WHEN** the user selects an Android Google account and the server receives a valid ID token
- **THEN** registration or sign-in succeeds without a seporsee email OTP
- **AND** an address collision with an unlinked identity requires proof of control of the existing account before linking

#### Scenario: Choose Google from registration with an existing account
- **WHEN** a linked Google account authenticates through registration or the email verification alternative
- **THEN** the app opens Home if onboarding is complete or resumes the saved onboarding step
- **AND** a new Google account starts onboarding at the first step

#### Scenario: Recover account access
- **WHEN** the user resets a password using valid verification proof
- **THEN** the recovery code or link works once and the system revokes affected old sessions

#### Scenario: Open the app with a persisted session
- **WHEN** the user opens the app again
- **THEN** the app follows the available session, email and onboarding state and distinguishes expiry from temporary network failure

#### Scenario: Rotate a device session
- **WHEN** a valid refresh token is exchanged
- **THEN** the system issues new access and refresh tokens under the existing session deadline and invalidates the previous pair
- **AND** reuse of a consumed refresh token revokes that device session

### Requirement: Onboarding and preferences

The system SHALL allow progressive collection of nutrition focuses, allergies, explanation style and home summary visibility. Users SHALL be able to skip optional choices and update them in Profile.

#### Scenario: Store focuses and allergies
- **WHEN** the user selects several focuses, adds or removes a custom allergen, or selects Tidak ada
- **THEN** the system stores all valid choices and distinguishes unanswered, no reported allergies, and a list of allergens

#### Scenario: Hide the home summary
- **WHEN** the user turns off the summary
- **THEN** the app hides the summary and trend while retaining the records and access to journal history

### Requirement: Account and data controls

The system SHALL provide access to versioned legal documents, allowed identity changes, management of photos and data, logout, and account deletion after impact review and final confirmation.

#### Scenario: Log out
- **WHEN** the user chooses Keluar
- **THEN** the system revokes the device session and other accounts on the device cannot see the previous account's local copy

#### Scenario: Cancel account deletion
- **WHEN** the user cancels before final confirmation
- **THEN** the account and data remain available

#### Scenario: Confirm account deletion
- **WHEN** the user confirms with a valid session and the required re-verification
- **THEN** the system revokes sessions, starts account and derived-data deletion, and accurately reports completion or pending state
