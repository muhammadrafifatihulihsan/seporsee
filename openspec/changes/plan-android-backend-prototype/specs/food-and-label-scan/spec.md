# Meal and Label Scan

## Purpose

Accept ready-to-eat meals or nutrition labels and produce correctable, traceable nutrition results.

## ADDED Requirements

### Requirement: Pre-upload gate

The app SHALL check camera, gallery and assistant-camera photos before uploading. The meal path SHALL require a food signal and no applicable selected or detected label path. Sufficient table evidence SHALL route a photo to label OCR. The app SHALL hold the upload when it finds neither food classification nor sufficient packaged-food evidence.

#### Scenario: Open camera or gallery from Home
- **WHEN** the user opens Scan, the gallery or the label shortcut from Home
- **THEN** the app opens the shared capture flow with a portrait 3:4 preview or the native gallery picker
- **AND** local object detection and Latin OCR both run before an image can be uploaded

#### Scenario: Read packaged-food ingredients
- **WHEN** food classification does not detect a meal but OCR detects an ingredients heading with multiple food markers
- **THEN** the image is classified as a product for photo comparison
- **AND** a readable nutrition table is required to open the numeric label workflow

#### Scenario: Eligible meal image
- **WHEN** the device detects food and the user chooses Analisis dengan AI after reviewing details
- **THEN** the app sends the resized, compressed image and reviewed details
- **AND** the vision model returns identity and component candidates for user review

#### Scenario: Detect a package and nutrition table
- **WHEN** the image contains table markings and nutrient rows with valid numbers and units
- **THEN** the app opens the OCR result for review
- **AND** initial label calculation can use structured data alone

#### Scenario: Blurred or unreadable photo
- **WHEN** neither path matches or essential label fields remain illegible after suitable preprocessing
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

### Requirement: Label confirmation and consumption basis

The system SHALL support individual or bulk corrections and distinguish per serving, per package, and consumed portion. Package totals SHALL depend on a known basis and servings count.

#### Scenario: Save one serving from a four-serving pack
- **WHEN** the confirmed label shows 140 kcal per serving and the user chooses one of four servings
- **THEN** the system can display 560 kcal per package and records 140 kcal as the chosen consumption

#### Scenario: Unknown serving count
- **WHEN** servings per package are unknown
- **THEN** package calculations are unavailable and valid per-serving values remain visible
