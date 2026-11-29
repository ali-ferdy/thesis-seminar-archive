# Thesis Seminar Archive \& Monitoring System

An operational tracking, digital archiving, and data quality monitoring system for undergraduate thesis seminars in Mathematics and Actuarial Science.

**Live Dashboard:** [Seminar Monitoring Dashboard on Tableau Public](https://public.tableau.com/app/profile/ferdy.aliansyah/viz/SeminarMonitoringDashboard/01_Operational_Overview)

\---

## Overview

Academic seminar schedules are frequently announced via unstructured text messages and logged in loosely formatted spreadsheets, leading to duplicate entries, inconsistent thesis titles, and missing timestamps. This project structures that workflow into two separated tracks: an automated scheduling pipeline for daily operations and a relational PostgreSQL archive with automated validation rules feeding an anonymized Tableau Public dashboard.

**Key Focus Areas:**

* Relational database modeling across staging, reference, core, and audit layers
* Structured digital archiving and batch synchronization
* Automated data quality validation prior to public reporting
* Privacy-by-design separation between operational records and analytical views

\---

## System Architecture

\~\~\~text
Google Forms (Student Seminar Announcements)
        |
        v
Google Sheets: Operational Log (11 columns: Timestamp, Name, NIM, Supervisors, Venue, etc.)
   |                                           |
   | (Google Apps Script:                      | (Curation \& Enrichment:
   |  Regex Extraction \& Calendar Sync)        |  Strip PII/Venue, Derive Major \& Cohort,
   v                                           |  Classify Thesis Group \& Topic)
Google Calendar                                v
("Seminar Hasil Tracker")            Curated Archive CSV
                                               |
                                               v
                                     Python ETL Pipeline
                                     (ISO-First Date Parser, Upsert \& Audit Snapshot)
                                               |
                                               v
                                     PostgreSQL (`thesis\_monitor`, schema: `academic\_ops`)
                                       ├── Staging Layer (`stg\_seminar\_hasil`)
                                       ├── Reference Layer (`major`, `cohort`, `topic`)
                                       ├── Core Layer (`student`, `thesis`, `seminar`)
                                       └── Audit Layer (`dq\_audit\_log`)
                                               |
                                               v
                                     Anonymized SQL Views -> Tableau Public (3-Page Dashboard)
\~\~\~

\---

## Database Design (`academic\_ops`)

The relational schema in PostgreSQL separates raw ingestion from normalized operational entities and quality logs. Full DDL definitions and views are documented in the `sql/` directory.

|Layer|Objects|Purpose|
|-|-|-|
|**Staging**|`stg\_seminar\_hasil`|Captures raw curated imports before normalization and deduplication|
|**Reference**|`major`, `cohort`, `topic`|Standardized lookup tables with case-insensitive uniqueness on research topics|
|**Core**|`student`, `thesis`, `seminar`|Normalized entities enforcing referential integrity and valid thesis group constraints|
|**Audit**|`dq\_audit\_log`|Persists batch-level row counts, validation issue counts, and schedule completeness|
|**Views**|`vw\_seminar\_current`, `vw\_tableau\_seminar\_ops`, `vw\_tableau\_dq\_current`, `vw\_tableau\_dq\_history`|Resolves latest schedule per thesis via window functions, strips PII, maps English labels, and feeds Tableau|

\---

## Automation Highlights

To keep operational credentials and institution-specific parsing rules private, automation scripts are not published in this showcase repository. Key engineering safeguards implemented in the private pipeline include:

* **Operational Scheduling (Google Apps Script):** Automatically sanitizes Unicode/emoji formatting from announcement text, extracts structured fields via regex, and synchronizes events to Google Calendar with script locking to prevent race conditions.
* **ETL \& Archiving (Python):** Uses an ISO-first date parser (`YYYY-MM-DD` prioritized, with safe `DD/MM/YYYY` fallback) to prevent month-day swaps, performs idempotent upserts into PostgreSQL, logs audit snapshots per run, and enforces a pre-export PII guardrail that aborts if restricted columns (`student\_id`, `thesis\_title`, `nama`, `nim`) appear in output views.

\---

## Data Quality \& Validation Rules

Every sync run executes six automated checks in PostgreSQL (`vw\_tableau\_dq\_current`) to surface structural and content anomalies prior to reporting. As of the latest sync (`26 Nov 2026`, `391` archived students), all checks report `0` unresolved issues and `100.0%` schedule completeness.

|#|Check Category|Data Layer|Purpose|Current Status|
|:-:|-|-|-|-|
|1|Missing Seminar Date|Core (`seminar`)|Ensures every recorded seminar has a valid date|0 (Clean)|
|2|Missing Start Time|Core (`seminar`)|Verifies schedule time completeness for slot tracking|0 (Clean)|
|3|Students Without Thesis Record|Core (`student` vs `thesis`)|Maintains referential integrity between student and thesis tables|0 (Clean)|
|4|Repeated Staging Rows|Staging (`stg\_seminar\_hasil`)|Detects duplicate imports from source spreadsheets|0 (Consolidated)|
|5|Title Conflicts per Student ID|Staging (`stg\_seminar\_hasil`)|Catches inconsistent thesis titles across multiple syncs|0 (Resolved)|
|6|Multiple Seminar Dates per Thesis|Core (`seminar`)|Flags duplicate seminar records linked to one thesis|0 (Resolved)|

\---

## Dashboard Views

### 1\. Operational Overview

Tracks core workload metrics (Total Students, Avg. Seminars/Month, Daily Peak Load, Max Concurrent Slot), monthly volume with a dynamic July 2024 complete-archive cutoff, and distribution by cohort and major.

!\[Operational Overview](assets/01\_operational\_overview.png)

### 2\. Schedule \& Topic

Visualizes a day-and-hour schedule density heatmap, top 5 busiest seminar dates, thesis group share across cohorts, and top 15 research topics.

!\[Schedule and Topic](assets/02\_schedule\_and\_topics.png)

### 3\. Data Quality \& Log

Reports live validation status across all six PostgreSQL audit checks alongside batch-level sync history and completeness tracking.

!\[Data Quality and Log](assets/03\_data\_quality\_log.png)

\---

## Tech Stack

* **Database \& Validation:** PostgreSQL, SQL
* **Automation \& ETL:** Python (`pandas`, `psycopg2`), Google Sheets, Google Apps Script, Google Calendar
* **Visualization:** Tableau Public

\---

## Repository Structure

\~\~\~text
thesis-seminar-archive/
├── README.md
├── sql/
│   ├── 01\_schema\_tables.sql        # Schema and DDL for 8 staging, reference, core, and audit tables
│   ├── 02\_views\_tableau.sql        # Latest-schedule deduplication and anonymized Tableau operational view
│   └── 03\_dq\_audit\_checks.sql      # Automated 6-rule data quality view and audit history view
└── assets/
    ├── 01\_operational\_overview.png
    ├── 02\_schedule\_and\_topics.png
    └── 03\_data\_quality\_log.png
\~\~\~

\---

## Privacy, Archive Coverage \& Usage Notes

* **Privacy:** Student names, student IDs (NIM), supervisor names, and full thesis titles are excluded from all public views and exports. Raw datasets and operational automation scripts are maintained privately.
* **Archive Coverage:** Records prior to July 2024 represent a partial archive; complete operational tracking begins from July 2024 onward.
* **Usage Notice:** All rights reserved. This repository is published strictly for portfolio documentation and case-study review, not for redistribution or deployment.

