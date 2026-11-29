-- =============================================================================
-- 02_views_tableau.sql
-- Database : thesis_monitor
-- Schema   : academic_ops
-- Purpose  : Operational SQL views for Tableau Public export.
--            Strips PII (student_id, full thesis_title), resolves latest
--            seminar record per thesis, and standardizes labels to English.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Latest Seminar Record per Thesis (Dependency for vw_tableau_seminar_ops)
-- -----------------------------------------------------------------------------

CREATE OR REPLACE VIEW academic_ops.vw_seminar_current AS
SELECT
    seminar_id,
    thesis_id,
    seminar_date,
    start_time,
    submitted_at
FROM (
    SELECT
        se.seminar_id,
        se.thesis_id,
        se.seminar_date,
        se.start_time,
        se.submitted_at,
        row_number() OVER (
            PARTITION BY se.thesis_id
            ORDER BY se.submitted_at DESC NULLS LAST, se.seminar_id DESC
        ) AS rn
    FROM academic_ops.seminar se
) ranked
WHERE rn = 1;

-- -----------------------------------------------------------------------------
-- 2. Anonymized Operational View for Tableau Public
-- -----------------------------------------------------------------------------

CREATE OR REPLACE VIEW academic_ops.vw_tableau_seminar_ops AS
SELECT
    se.seminar_id,
    th.thesis_id,
    CASE ma.major_name
        WHEN 'Matematika' THEN 'Mathematics'
        WHEN 'Aktuaria'   THEN 'Actuarial Science'
        ELSE ma.major_name
    END AS major_name,
    st.cohort_year,
    CASE th.thesis_group
        WHEN 'Matematika Aktuaria'  THEN 'Actuarial Mathematics'
        WHEN 'Riset Operasi'        THEN 'Operations Research'
        WHEN 'Pemodelan Matematika' THEN 'Mathematical Modeling'
        WHEN 'Matematika Komputasi' THEN 'Computational Mathematics'
        WHEN 'Matematika Murni'     THEN 'Pure Mathematics'
        ELSE th.thesis_group
    END AS thesis_group,
    CASE tp.topic_name
        WHEN 'Matematika Asuransi'   THEN 'Insurance Mathematics'
        WHEN 'Penjadwalan'           THEN 'Scheduling'
        WHEN 'Analisis Time Series'  THEN 'Time Series Analysis'
        WHEN 'Analisis Deret Waktu'  THEN 'Time Series Analysis'
        WHEN 'Optimasi Portofolio'   THEN 'Portfolio Optimization'
        WHEN 'Epidemiologi'          THEN 'Epidemiology'
        WHEN 'Lindung Nilai'         THEN 'Hedging'
        WHEN 'Matematika Keuangan'   THEN 'Financial Mathematics'
        WHEN 'Manajemen Risiko'      THEN 'Risk Management'
        WHEN 'Mangsa-Pemangsa'       THEN 'Predator-Prey Modeling'
        WHEN 'Pemodelan Statistik'   THEN 'Statistical Modeling'
        WHEN 'Pemodelan Asuransi'    THEN 'Insurance Modeling'
        WHEN 'Optimasi Biaya'        THEN 'Cost Optimization'
        WHEN 'Teori Graf'            THEN 'Graph Theory'
        WHEN 'Aljabar'               THEN 'Algebra'
        WHEN 'Pemodelan Finansial'   THEN 'Financial Modeling'
        WHEN 'Optimasi Produksi'     THEN 'Production Optimization'
        WHEN 'Kriptografi'           THEN 'Cryptography'
        WHEN 'Optimasi Keuangan'     THEN 'Financial Optimization'
        WHEN 'Optimasi Transportasi' THEN 'Transportation Optimization'
        WHEN 'Koreksi Bias'          THEN 'Bias Correction'
        WHEN 'Kontrol Optimum'       THEN 'Optimal Control'
        WHEN 'Pemodelan Ekonomi'     THEN 'Economic Modeling'
        WHEN 'Optimasi Lokasi'       THEN 'Location Optimization'
        WHEN 'Optimasi Kepuasan'     THEN 'Satisfaction Optimization'
        WHEN 'Proses Stokastik'      THEN 'Stochastic Processes'
        WHEN 'Teori Antrean'         THEN 'Queueing Theory'
        WHEN 'Pemodelan Dinamik'     THEN 'Dynamic Modeling'
        WHEN 'Analisis Survival'     THEN 'Survival Analysis'
        WHEN 'Simulasi Komputasi'    THEN 'Computational Simulation'
        WHEN 'Metode Numerik'        THEN 'Numerical Methods'
        ELSE tp.topic_name
    END AS topic_name,
    se.seminar_date,
    EXTRACT(YEAR FROM se.seminar_date)::integer AS seminar_year,
    EXTRACT(MONTH FROM se.seminar_date)::integer AS seminar_month_num,
    date_trunc('month', se.seminar_date::timestamptz)::date AS seminar_month_start,
    EXTRACT(ISODOW FROM se.seminar_date)::integer AS weekday_num,
    CASE EXTRACT(ISODOW FROM se.seminar_date)::integer
        WHEN 1 THEN 'Monday'
        WHEN 2 THEN 'Tuesday'
        WHEN 3 THEN 'Wednesday'
        WHEN 4 THEN 'Thursday'
        WHEN 5 THEN 'Friday'
        WHEN 6 THEN 'Saturday'
        WHEN 7 THEN 'Sunday'
        ELSE 'Unscheduled'
    END AS weekday_name,
    se.start_time,
    EXTRACT(HOUR FROM se.start_time)::integer AS start_hour,
    CASE
        WHEN se.start_time IS NULL THEN 'Unscheduled'
        ELSE lpad(EXTRACT(HOUR FROM se.start_time)::integer::text, 2, '0') || ':00'
    END AS start_hour_label,
    CASE
        WHEN se.seminar_date IS NULL THEN 'Unscheduled'
        WHEN se.seminar_date < DATE '2024-07-01' THEN 'Partial (Pre-Jul 2024)'
        ELSE 'Complete (Jul 2024+)'
    END AS archive_status,
    (se.seminar_date IS NOT NULL AND se.start_time IS NOT NULL) AS is_schedule_complete
FROM academic_ops.vw_seminar_current se
JOIN academic_ops.thesis th  ON th.thesis_id  = se.thesis_id
JOIN academic_ops.student st ON st.student_id = th.student_id
JOIN academic_ops.major ma   ON ma.major_id   = st.major_id
JOIN academic_ops.topic tp   ON tp.topic_id   = th.topic_id;
