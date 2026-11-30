# Thesis Seminar Archive & Monitoring System

A structured digital archiving, operational scheduling, and data quality monitoring system for undergraduate thesis seminars in Mathematics and Actuarial Science.

**Live Dashboard:** [Seminar Monitoring Dashboard on Tableau Public](https://public.tableau.com/app/profile/ferdy.aliansyah/viz/SeminarMonitoringDashboard/01_Operational_Overview)

---

## Overview

Undergraduate thesis seminar schedules often circulate as unstructured broadcast messages (*jarkoman*) and loosely managed spreadsheets, creating manual calendar entry, duplicate submissions, conflicting thesis titles, and incomplete timestamps.

This project separates daily operational scheduling from long-term structured archiving:

- **Operational Scheduling Track:** Extracts structured metadata from incoming seminar broadcasts via regex parsing in Google Apps Script and syncs events directly to Google Calendar.
- **Structured Archive & Monitoring Track:** Curates records into a normalized PostgreSQL database (`staging`, `reference`, `core`, and `audit` layers), runs automated data quality checks, and exports anonymized operational views to Tableau Public.

---

## System Architecture

```text
Google Forms (Broadcast / Jarkoman Submissions)
        |
        v
Google Apps Script (Regex Parsing & Text Sanitization)
        |
        v
Google Sheets: Operational Log (11 columns)
   |                                        |
   | (Calendar Sync Automation)             | (Archive Curation: strip PII/venue,
   v                                        |  map Major/Cohort, classify Group & Topic)
Google Calendar                             v
                                  Curated Archive CSV
                                            |
                                            v
                                  Python ETL & PII Guard (Private)
                                            |
                                            v
                                  PostgreSQL (thesis_monitor, schema: academic_ops)
                                    |-- Staging   : stg_seminar_hasil
                                    |-- Reference : cohort, major, topic
                                    |-- Core      : student, thesis, seminar
                                    |-- Audit     : dq_audit_log
                                            |
                                            v
                                  Anonymized SQL Views -> Tableau Public (3 Pages)
```

---

## Database Design (`academic_ops`)

The `academic_ops` schema normalizes seminar records into eight tables and four active views (full DDL and view definitions are documented in [`sql/`](sql/)).

| Layer | Objects | Role |
| :--- | :--- | :--- |
| **Staging** | `stg_seminar_hasil` | Captures raw batch imports for auditing prior to normalization |
| **Reference** | `cohort`, `major`, `topic` | Controlled lookup tables with case-insensitive topic uniqueness (`uq_topic_name_lower`) |
| **Core** | `student`, `thesis`, `seminar` | Normalized entities enforcing referential integrity and allowed thesis groups (`chk_thesis_group`) |
| **Audit** | `dq_audit_log` | Persists batch row counts, validation issue counts, and schedule completeness per sync run |
| **Views** | `vw_seminar_current`, `vw_tableau_seminar_ops`, `vw_tableau_dq_current`, `vw_tableau_dq_history` | Resolves latest seminar per thesis, strips PII, standardizes English labels, and feeds Tableau Public |

---

## Data Quality & Validation Rules

Every sync batch runs six automated validation checks in PostgreSQL (`vw_tableau_dq_current`) and records a historical snapshot in `dq_audit_log`. As of the latest sync (`26 Nov 2026`, `383` archived students), all rules report `0` unresolved issues and `100.0%` schedule completeness.

| # | Check Category | Data Layer | Purpose | Current Status |
| :-: | :--- | :--- | :--- | :--- |
| 1 | Missing Seminar Date | Core (`seminar`) | Ensures every recorded seminar has a valid date | 0 (Clean) |
| 2 | Missing Start Time | Core (`seminar`) | Verifies start time completeness for slot tracking | 0 (Clean) |
| 3 | Students Without Thesis Record | Core (`student` vs `thesis`) | Maintains referential integrity between student and thesis tables | 0 (Clean) |
| 4 | Repeated Staging Rows | Staging (`stg_seminar_hasil`) | Detects repeated student entries in raw batch imports | 0 (Consolidated) |
| 5 | Title Conflicts per Student ID | Staging (`stg_seminar_hasil`) | Catches inconsistent thesis titles across submissions | 0 (Resolved) |
| 6 | Multiple Seminar Dates per Thesis | Core (`seminar`) | Flags reschedules or duplicate seminar dates per thesis | 0 (Resolved) |

---

## Dashboard Views

### 1. Operational Overview
Tracks core workload metrics (Total Students, Avg. Seminars/Month, Daily Peak Load, Max Concurrent Slot), monthly seminar volume with a dynamic July 2024 complete-archive cutoff, and distribution by cohort and major.

![Operational Overview](assets/01_operational_overview.png)

### 2. Schedule & Topic
Highlights day-and-hour schedule density, top 5 busiest seminar dates, thesis group share across cohorts, and top 15 research topics.

![Schedule and Topic](assets/02_schedule_and_topics.png)

### 3. Data Quality & Log
Displays live validation status across all six audit rules alongside batch-level pipeline sync history (`Run #1` through `Run #4`).

![Data Quality and Log](assets/03_data_quality_log.png)

---

## Automation Highlights (Private Scripts)

To keep operational workflows protected while documenting system design, the ETL and Apps Script source files are maintained privately. Key controls implemented in those scripts include:

- **Broadcast Extraction & Calendar Sync:** Strips invisible Unicode characters, emojis, and chat formatting before extracting schedule fields via regex and syncing to Google Calendar with execution locking.
- **Safe Date Parsing:** Enforces ISO-first (`YYYY-MM-DD`) parsing with `DD/MM/YYYY` fallback to prevent month-day swaps during ingestion.
- **Automated Audit Logging:** Computes all six quality metrics and schedule completeness directly inside PostgreSQL on every batch run.
- **Runtime PII Guard:** Cross-checks exported columns before writing Tableau CSVs and aborts export if sensitive columns (`student_id`, `thesis_title`, `nama`, `nim`) appear.

---

## Repository Contents

- [`sql/01_schema_tables.sql`](sql/01_schema_tables.sql): Table definitions, constraints, and indexes across staging, reference, core, and audit layers.
- [`sql/02_views_tableau.sql`](sql/02_views_tableau.sql): Latest-seminar resolver (`vw_seminar_current`) and anonymized operational view (`vw_tableau_seminar_ops`).
- [`sql/03_dq_audit_checks.sql`](sql/03_dq_audit_checks.sql): Six automated data quality checks (`vw_tableau_dq_current`) and sync audit history view (`vw_tableau_dq_history`).
- [`assets/`](assets/): Dashboard screenshots rendered in this documentation.

## Tech Stack

- **Database:** PostgreSQL
- **Automation & ETL:** Python, SQL, Google Apps Script, Google Forms, Google Sheets, Google Calendar
- **Monitoring:** Tableau Public

## Notes & Usage Notice

- **Privacy:** Student names, student IDs (NIM), supervisor names, venues, and full thesis titles are excluded from all public views and exports.
- **Archive Coverage:** Records prior to July 2024 represent a partial archive; complete tracking begins in July 2024.
- **Usage Notice:** All Rights Reserved. This repository is published strictly for portfolio documentation and case study review, not for redistribution or reuse without permission.
