# Checklist Import Test Fixtures

This directory contains representative Excel workbooks used to develop and validate the CertiTrack Bank Checklist import functionality.

## Files

| File | Type | Expected worksheets |
|---|---|---|
| system-qa06-sample.xlsx | System Checklist | QA-05 |
| manufacturing-factory1-sample.xlsx | Manufacturing / Shift | LA, ST, SMT, INJ |
| product-factory1-sample.xlsx | Product Checklist | PO, EVA, LA |

## Fixture requirements

- Preserve original worksheet structure and ordering.
- Preserve merged cells, blank continuation rows, formulas, and relevant formatting.
- Preserve question hierarchy, numbering, clauses, and source grouping.
- Preserve representative duplicate and conflicting records where applicable.
- Sanitize confidential information without changing the workbook layout.

## Usage

These files are test fixtures only.

They must never be imported automatically into a production database.

Parser tests should validate:
- Parsed record counts.
- Hierarchy and field mapping.
- Source worksheet provenance.
- Duplicate detection.
- Missing and malformed values.
- Import preview diagnostics.
- Deterministic parsing results.