# Meal and Label Scan

## Purpose

Accept ready-to-eat meals or nutrition labels and produce correctable, traceable nutrition results.

## ADDED Requirements

### Requirement: Pre-upload gate

The app SHALL check camera, gallery and assistant-camera photos before uploading. It SHALL use the same local classification for these entry points and route based on the detected evidence. The meal path SHALL require a food signal. Packaged-food evidence takes priority when both checks match. The app SHALL hold the upload when it finds neither food classification nor sufficient packaged-food evidence.

#### Scenario: Open camera or gallery from Home
- **WHEN** the user opens Scan or the gallery from Home
- **THEN** the app opens the shared capture flow with a portrait 3:4 preview or the native gallery picker
- **AND** the app decodes and bounds the image locally before ML Kit examines it
- **AND** the scan checks food classification and Latin OCR before upload without a user-selected scan type

#### Scenario: Compatible gallery formats and large camera photos
- **WHEN** the device can decode a JPEG, PNG, WebP, or HEIF image within supported input limits
- **THEN** the same local food and packaging checks apply to its normalized copy
- **AND** eligible image uploads use a new JPEG of at most 1,280 pixels on the longest side and 5 MiB

#### Scenario: Damaged file
- **WHEN** the selected file cannot be decoded
- **THEN** the app reports a file error before running ML Kit

#### Scenario: One local check fails
- **WHEN** an available local check provides relevant evidence and the other check fails
- **THEN** the evidence from the successful check can make the photo eligible

#### Scenario: Read packaged-food ingredients
- **WHEN** food classification does not detect a meal but OCR detects an ingredients heading with multiple food markers
- **THEN** the image is classified as a product even if OCR reads no usable numbers
- **AND** shared capture opens package analysis while capture launched from comparison returns a product attachment

#### Scenario: Eligible meal image
- **WHEN** the device detects food and the user chooses Analisis dengan AI after reviewing details
- **THEN** the app sends the resized, compressed image and reviewed details
- **AND** the vision model returns identity and component candidates for user review

#### Scenario: Detect a package and nutrition table
- **WHEN** local OCR finds sufficient package or label evidence and the user chooses Analisis label
- **THEN** the app sends the normalized photo for vision analysis via an owned, active scan draft
- **AND** the model reads visible values, units, servings and ingredients for review
- **AND** the app keeps unknown values empty and the backend calculates only from user-confirmed inputs

#### Scenario: Recover from failed label analysis
- **WHEN** an upload or vision request is temporarily unavailable
- **THEN** the screen keeps the selected photo and offers a retry
- **AND** it reuses an uploaded draft until that draft becomes unavailable

#### Scenario: Blurred or unrelated photo
- **WHEN** neither path provides relevant evidence after preprocessing
- **THEN** the app explains how to retake the photo and withholds its analysis upload

#### Scenario: Gate unavailable
- **WHEN** camera permission is denied or the on-device check is unready
- **THEN** the app explains the actual state and offers applicable recovery such as gallery, retry, or permission settings

### Requirement: Confirm the meal before calculation

The system SHALL let the user review and correct food name, components, portion and preparation before confirming an estimate. Portion entry SHALL support small, medium, large, or grams. Dictation SHALL produce an optional, editable description.

#### Scenario: Correct a mixed meal
- **WHEN** candidates include an incorrect component or miss a known one
- **THEN** the user can replace the identity or add and remove components before confirming the calculation

#### Scenario: Dictation fails
- **WHEN** transcription is unavailable or stops
- **THEN** the app preserves the existing description and allows typing

#### Scenario: Dictate a meal description
- **WHEN** the user records a description and taps stop
- **THEN** the app appends the recognized Indonesian text to the existing description
- **AND** partial text can stay in the field if the recognizer has no final result

#### Scenario: Edit portion after a result
- **WHEN** the user confirms a new portion
- **THEN** the system recalculates from a matching source and produces a new result revision
- **AND** the result revision does not alter saved entries unless the user edits them explicitly

### Requirement: Source-backed estimates

Each nutrition value SHALL be traceable to structured composition data, a user-corrected label or an explainable recipe. Results SHALL show the unit basis, serving, assumptions and limits.

#### Scenario: Sufficient source match
- **WHEN** confirmed food and portion match a composition record
- **THEN** the result includes available energy, macronutrients and other nutrients with units and sources
- **AND** ranges and qualitative labels appear only with supporting criteria

#### Scenario: Insufficient source or serving
- **WHEN** available data cannot support a calculation
- **THEN** the system identifies the unavailable value and explains completeness
- **AND** energy estimates with missing components omit a whole-meal range

#### Scenario: Understand nutrition values and next steps
- **WHEN** a person reviews a confirmed meal estimate
- **THEN** a featured energy card shows the numeric estimate and supported range, and icon cards show each available nutrient with its unit
- **AND** Ringkasan, Saran and Catatan perhitungan appear as separate sections in that order
- **AND** fresh advice compares complete Jakarta-day journal totals and the selected portion against general label references for available nutrients
- **AND** an absent value is never treated as measured zero

#### Scenario: Look up an unfamiliar ingredient in a photo
- **WHEN** an image candidate cannot be matched to a published nutrition record directly
- **THEN** the configured search service may corroborate a proposed equivalent using public food terms
- **AND** the estimate uses quantities from a matching published record for the same preparation
- **AND** the app explains incomplete estimates in plain language

#### Scenario: Finish saving a scan
- **WHEN** a confirmed scan is saved to the journal
- **THEN** the app opens History and closes the active result flow
- **AND** a retry of an interrupted save uses the original save request

#### Scenario: Reopen a saved journal estimate
- **WHEN** a meal analysis is opened again for the same active account, scan ID and saved revision
- **THEN** a cached immutable result can be read from encrypted app storage without another analysis-detail request
- **AND** a cache miss or different revision fetches from the API
- **AND** ending the local account session clears the cache

### Requirement: Label confirmation and consumption basis

The system SHALL support individual or bulk corrections and distinguish per serving, per package, and consumed portion. Package totals SHALL depend on a known basis and servings count.

#### Scenario: Review and save package details
- **WHEN** the user prepares a package scan for analysis
- **THEN** they can enter the servings consumed, an optional category and a short description
- **AND** the user can review the detected category and label data before saving
- **AND** the journal preserves the selected category and description

#### Scenario: Save one serving from a four-serving pack
- **WHEN** the confirmed label shows 140 kcal per serving and the user chooses one of four servings
- **THEN** the system can display 560 kcal per package and records 140 kcal as the chosen consumption

#### Scenario: Unknown serving count
- **WHEN** servings per package are unknown
- **THEN** package calculations are unavailable and valid per-serving values remain visible
