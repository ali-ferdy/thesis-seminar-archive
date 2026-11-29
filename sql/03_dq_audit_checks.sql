-- =============================================================================
-- 03_dq_audit_checks.sql
-- Database : thesis_monitor
-- Schema   : academic_ops
-- Purpose  : Automated data quality validation views covering 6 audit rules
--            across staging and core layers, plus batch sync log history.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Current Data Quality Status (6 Validation Rules)
-- -----------------------------------------------------------------------------

CREATE OR REPLACE VIEW academic_ops.vw_tableau_dq_current AS
WITH metrics AS (
    SELECT
        -- Rule 1: Seminars missing a scheduled date
        (
            SELECT count(*)
            FROM academic_ops.seminar
            WHERE seminar_date IS NULL
        ) AS missing_date,

        -- Rule 2: Seminars missing a start time
        (
            SELECT count(*)
            FROM academic_ops.seminar
            WHERE start_time IS NULL
        ) AS missing_time,

        -- Rule 3: Students without a corresponding thesis record
        (
            SELECT count(*)
            FROM academic_ops.student st
            LEFT JOIN academic_ops.thesis th
                ON th.student_id = st.student_id
            WHERE th.thesis_id IS NULL
        ) AS orphan_stu,

        -- Rule 4: Repeated student rows detected in staging
        (
            SELECT GREATEST(count(*) - count(DISTINCT student_id), 0::bigint)
            FROM academic_ops.stg_seminar_hasil
        ) AS dup_stg,

        -- Rule 5: Conflicting thesis titles under the same student_id in staging
        (
            SELECT count(*)
            FROM (
                SELECT student_id
                FROM academic_ops.stg_seminar_hasil
                GROUP BY student_id
                HAVING count(DISTINCT btrim(thesis_title)) > 1
            ) t
        ) AS title_conf,

        -- Rule 6: Multiple distinct seminar dates attached to a single thesis
        (
            SELECT count(*)
            FROM (
                SELECT thesis_id
                FROM academic_ops.seminar
                WHERE seminar_date IS NOT NULL
                GROUP BY thesis_id
                HAVING count(DISTINCT seminar_date) > 1
            ) s
        ) AS multi_date
)
SELECT
    1 AS check_order,
    'Missing Seminar Date' AS check_category,
    'Core (seminar)' AS data_layer,
    missing_date AS issue_count,
    CASE WHEN missing_date = 0 THEN 'Clean' ELSE 'Needs Review' END AS status
FROM metrics

UNION ALL

SELECT
    2 AS check_order,
    'Missing Start Time' AS check_category,
    'Core (seminar)' AS data_layer,
    missing_time AS issue_count,
    CASE WHEN missing_time = 0 THEN 'Clean' ELSE 'Needs Review' END AS status
FROM metrics

UNION ALL

SELECT
    3 AS check_order,
    'Students Without Thesis Record' AS check_category,
    'Core (student vs thesis)' AS data_layer,
    orphan_stu AS issue_count,
    CASE WHEN orphan_stu = 0 THEN 'Clean' ELSE 'Needs Review' END AS status
FROM metrics

UNION ALL

SELECT
    4 AS check_order,
    'Repeated Staging Rows' AS check_category,
    'Staging (stg_seminar_hasil)' AS data_layer,
    dup_stg AS issue_count,
    CASE WHEN dup_stg = 0 THEN 'Consolidated' ELSE 'Needs Review' END AS status
FROM metrics

UNION ALL

SELECT
    5 AS check_order,
    'Title Conflicts per Student ID' AS check_category,
    'Staging (stg_seminar_hasil)' AS data_layer,
    title_conf AS issue_count,
    CASE WHEN title_conf = 0 THEN 'Resolved' ELSE 'Needs Verification' END AS status
FROM metrics

UNION ALL

SELECT
    6 AS check_order,
    'Multiple Seminar Dates per Thesis' AS check_category,
    'Core (seminar)' AS data_layer,
    multi_date AS issue_count,
    CASE WHEN multi_date = 0 THEN 'Resolved' ELSE 'Needs Verification' END AS status
FROM metrics;

-- -----------------------------------------------------------------------------
-- 2. Pipeline Sync & Audit Log History
-- -----------------------------------------------------------------------------

CREATE OR REPLACE VIEW academic_ops.vw_tableau_dq_history AS
SELECT
    run_id,
    checked_at,
    CASE
        WHEN source_note ILIKE '%Sinkronisasi berkala%'
            THEN 'Scheduled sync from Google Sheets archive'
        ELSE source_note
    END AS source_note,
    total_staging_rows,
    total_students,
    total_seminars,
    missing_seminar_date,
    missing_start_time,
    orphan_students,
    staging_duplicate_rows,
    title_conflict_ids,
    multi_date_theses,
    schedule_completeness_pct
FROM academic_ops.dq_audit_log
ORDER BY checked_at DESC, run_id DESC;
