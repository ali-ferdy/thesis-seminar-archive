-- =============================================================================
-- 01_schema_tables.sql
-- Database : thesis_monitor
-- Schema   : academic_ops
-- Purpose  : Relational schema definition covering staging, reference, core,
--            and data quality audit layers for undergraduate thesis seminars.
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS academic_ops;

-- -----------------------------------------------------------------------------
-- 1. Staging Layer
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS academic_ops.stg_seminar_hasil (
    stg_id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    submitted_at      text NULL,
    student_id        text NULL,
    major_name        text NULL,
    cohort_year       text NULL,
    thesis_title      text NULL,
    thesis_group      text NULL,
    topic_name        text NULL,
    thesis_start_date text NULL,
    seminar_date      text NULL,
    start_time        text NULL
);

-- -----------------------------------------------------------------------------
-- 2. Reference / Lookup Tables
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS academic_ops.cohort (
    cohort_year       smallint PRIMARY KEY,
    thesis_start_date date NULL
);

CREATE TABLE IF NOT EXISTS academic_ops.major (
    major_id          integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    major_name        varchar(80) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS academic_ops.topic (
    topic_id          integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    topic_name        varchar(120) NOT NULL UNIQUE
);

-- Enforce case-insensitive and whitespace-trimmed uniqueness on topic names
CREATE UNIQUE INDEX IF NOT EXISTS uq_topic_name_lower
    ON academic_ops.topic (lower(btrim(topic_name)));

-- -----------------------------------------------------------------------------
-- 3. Core Layer (Normalized Entities)
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS academic_ops.student (
    student_id        varchar(30) PRIMARY KEY,
    major_id          integer NOT NULL,
    cohort_year       smallint NOT NULL,
    CONSTRAINT student_cohort_year_fkey
        FOREIGN KEY (cohort_year) REFERENCES academic_ops.cohort (cohort_year),
    CONSTRAINT student_major_id_fkey
        FOREIGN KEY (major_id) REFERENCES academic_ops.major (major_id)
);

CREATE INDEX IF NOT EXISTS idx_student_cohort
    ON academic_ops.student (cohort_year);

CREATE INDEX IF NOT EXISTS idx_student_major
    ON academic_ops.student (major_id);

CREATE TABLE IF NOT EXISTS academic_ops.thesis (
    thesis_id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    student_id        varchar(30) NOT NULL UNIQUE,
    topic_id          integer NOT NULL,
    thesis_title      text NOT NULL,
    thesis_group      varchar(50) NOT NULL,
    CONSTRAINT chk_thesis_group CHECK (
        thesis_group IN (
            'Matematika Aktuaria',
            'Riset Operasi',
            'Pemodelan Matematika',
            'Matematika Komputasi',
            'Matematika Murni'
        )
    ),
    CONSTRAINT thesis_student_id_fkey
        FOREIGN KEY (student_id) REFERENCES academic_ops.student (student_id),
    CONSTRAINT thesis_topic_id_fkey
        FOREIGN KEY (topic_id) REFERENCES academic_ops.topic (topic_id)
);

CREATE INDEX IF NOT EXISTS idx_thesis_topic
    ON academic_ops.thesis (topic_id);

CREATE TABLE IF NOT EXISTS academic_ops.seminar (
    seminar_id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    thesis_id         bigint NOT NULL,
    seminar_date      date NULL,
    start_time        time NULL,
    submitted_at      timestamp NULL,
    CONSTRAINT seminar_thesis_id_fkey
        FOREIGN KEY (thesis_id) REFERENCES academic_ops.thesis (thesis_id)
);

CREATE INDEX IF NOT EXISTS idx_seminar_date
    ON academic_ops.seminar (seminar_date);

CREATE INDEX IF NOT EXISTS idx_seminar_thesis
    ON academic_ops.seminar (thesis_id);

-- -----------------------------------------------------------------------------
-- 4. Data Quality Audit Layer
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS academic_ops.dq_audit_log (
    run_id                    bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    checked_at                timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
    source_note               text NULL,
    total_staging_rows        integer NOT NULL,
    total_students            integer NOT NULL,
    total_seminars            integer NOT NULL,
    missing_seminar_date      integer NOT NULL,
    missing_start_time        integer NOT NULL,
    orphan_students           integer NOT NULL,
    staging_duplicate_rows    integer NOT NULL,
    title_conflict_ids        integer NOT NULL,
    multi_date_theses         integer NOT NULL,
    schedule_completeness_pct numeric(5, 2) NOT NULL
);
