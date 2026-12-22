CREATE OR REPLACE TABLE dev.credit_collections.agg_loan_portfolio_monthly_rollrate
TBLPROPERTIES (
    'retention_days' = '1' -- ou 'ttl' = '1', 'dias_expiracao' = '-1', etc.
) AS (

    WITH foto_mensal AS (

        SELECT
              CAST(DATE_FORMAT(snapshot_date, 'yyyyMM') AS INT) AS mes_ref
            , CAST(DATE_FORMAT(ADD_MONTHS(snapshot_date, -1), 'yyyyMM') AS INT) AS mes_ref_m1
            , CAST(DATE_FORMAT(ADD_MONTHS(snapshot_date, 1), 'yyyyMM') AS INT) AS mes_ref_proximo
            , user_id
            , contract_id
            , due_days
            , outstanding_amount
            , creation_cohort
            , CAST(REPLACE(creation_cohort, '-', '') AS INT)    AS mes_originacao
            , snapshot_date
        FROM prod.credit_collections.snap_loan_unified_portfolio
        WHERE 1=1
          AND snapshot_date >= ADD_MONTHS(TRUNC(CURRENT_DATE(), 'MM'), -4)
        QUALIFY (is_end_of_month = true OR snapshot_date = MAX(snapshot_date) OVER (PARTITION BY entity))
            AND ROW_NUMBER() OVER (PARTITION BY contract_id, TRUNC(snapshot_date, 'MM') ORDER BY snapshot_date DESC) = 1
            AND outstanding_amount > 0
            AND user_id IS NOT NULL

    ),
    base_rollrate AS (

        SELECT
              COALESCE(m0.mes_ref, m1.mes_ref_proximo)                   AS mes_ref
            , COALESCE(m0.user_id, m1.user_id)                           AS user_id
            , COALESCE(m0.contract_id, m1.contract_id)                   AS contract_id
            , CASE WHEN m0.mes_ref = m0.mes_originacao THEN 1 ELSE 0 END AS flag_originacao_mes_ref
            , CASE WHEN m0.mes_ref = m0.mes_originacao AND (m0.due_days >= 1 AND m0.due_days <= 30) THEN 1 ELSE 0 END AS flag_rolagem_originacao
            , COALESCE(m0.creation_cohort, m1.creation_cohort)           AS creation_cohort
            , COALESCE(m0.mes_originacao, m1.mes_originacao)             AS mes_originacao
            , m0.due_days                                                AS due_days_mes_ref
            , CASE WHEN m0.contract_id IS NULL THEN 'saiu_da_base'
                   WHEN m0.due_days IS NULL OR m0.due_days <= 0 THEN 'current'
                   WHEN m0.due_days <= 30 THEN '1-30'
                   WHEN m0.due_days <= 60 THEN '31-60'
                   WHEN m0.due_days <= 90 THEN '61-90'
                   WHEN m0.due_days <= 120 THEN '91-120'
                   WHEN m0.due_days <= 150 THEN '121-150'
                   WHEN m0.due_days <= 180 THEN '151-180'
                   ELSE '>180 (wo)'
              END                                                        AS bucket_mes_ref
            , m0.outstanding_amount                                      AS outstanding_amount_mes_ref
            , m1.due_days                                                AS due_days_mes_ref_m1
            , CASE WHEN m1.contract_id IS NULL THEN 'sem_m1'
                   WHEN m1.due_days IS NULL OR m1.due_days <= 0 THEN 'current'
                   WHEN m1.due_days <= 30 THEN '1-30'
                   WHEN m1.due_days <= 60 THEN '31-60'
                   WHEN m1.due_days <= 90 THEN '61-90'
                   WHEN m1.due_days <= 120 THEN '91-120'
                   WHEN m1.due_days <= 150 THEN '121-150'
                   WHEN m1.due_days <= 180 THEN '151-180'
                   ELSE '>180 (wo)'
              END                                                        AS bucket_mes_ref_m1
            , m1.outstanding_amount                                      AS outstanding_amount_mes_ref_m1
            , m0.snapshot_date                                           AS snapshot_date_mes_ref
            , m1.snapshot_date                                           AS snapshot_date_mes_ref_m1
        FROM foto_mensal AS m0
        FULL OUTER JOIN foto_mensal AS m1 ON m0.contract_id = m1.contract_id AND m0.mes_ref_m1 = m1.mes_ref
        WHERE 1=1
          AND COALESCE(m0.mes_ref, m1.mes_ref_proximo) >= CAST(DATE_FORMAT(ADD_MONTHS(CURRENT_DATE(), -3), 'yyyyMM') AS INT)
          AND COALESCE(m0.mes_ref, m1.mes_ref_proximo) <= CAST(DATE_FORMAT(CURRENT_DATE(), 'yyyyMM') AS INT)

    )

    SELECT
          a.mes_ref
        , a.user_id
        , a.contract_id
        , a.flag_originacao_mes_ref
        , a.flag_rolagem_originacao
        , a.creation_cohort
        , a.mes_originacao
        , a.due_days_mes_ref
        , a.bucket_mes_ref
        , a.outstanding_amount_mes_ref
        , a.due_days_mes_ref_m1
        , a.bucket_mes_ref_m1
        , a.outstanding_amount_mes_ref_m1
        , CASE WHEN flag_originacao_mes_ref = 1 THEN CONCAT('originou_to_', bucket_mes_ref)
               WHEN bucket_mes_ref_m1 = 'sem_m1' THEN 'sem_m1'
               WHEN bucket_mes_ref = 'saiu_da_base' THEN 'saiu_da_base'
               WHEN bucket_mes_ref_m1 = 'current' AND bucket_mes_ref = '1-30'     THEN 'current_to_1-30'
               WHEN bucket_mes_ref_m1 = '1-30'    AND bucket_mes_ref = '31-60'    THEN '1-30_to_31-60'
               WHEN bucket_mes_ref_m1 = '31-60'   AND bucket_mes_ref = '61-90'    THEN '31-60_to_61-90'
               WHEN bucket_mes_ref_m1 = '61-90'   AND bucket_mes_ref = '91-120'   THEN '61-90_to_91-120'
               WHEN bucket_mes_ref_m1 = '91-120'  AND bucket_mes_ref = '121-150'  THEN '91-120_to_121-150'
               WHEN bucket_mes_ref_m1 = '121-150' AND bucket_mes_ref = '151-180'  THEN '121-150_to_151-180'
               WHEN bucket_mes_ref_m1 = '151-180' AND bucket_mes_ref = '>180 (wo)' THEN '151-180_to_>180 (wo)'
               WHEN bucket_mes_ref_m1 = 'current' AND bucket_mes_ref = 'current'  THEN 'current_to_current'
               WHEN bucket_mes_ref_m1 = '1-30'    AND bucket_mes_ref = '1-30'     THEN '1-30_to_1-30'
               WHEN bucket_mes_ref_m1 = '31-60'   AND bucket_mes_ref = '31-60'    THEN '31-60_to_31-60'
               WHEN bucket_mes_ref_m1 = '61-90'   AND bucket_mes_ref = '61-90'    THEN '61-90_to_61-90'
               WHEN bucket_mes_ref_m1 = '91-120'  AND bucket_mes_ref = '91-120'   THEN '91-120_to_91-120'
               WHEN bucket_mes_ref_m1 = '121-150' AND bucket_mes_ref = '121-150'  THEN '121-150_to_121-150'
               WHEN bucket_mes_ref_m1 = '151-180' AND bucket_mes_ref = '151-180'  THEN '151-180_to_151-180'
               WHEN bucket_mes_ref_m1 = '>180 (wo)' AND bucket_mes_ref = '>180 (wo)' THEN '>180 (wo)_to_>180 (wo)'
               WHEN due_days_mes_ref < due_days_mes_ref_m1 THEN 'roll_back'
               ELSE 'outros'
          END AS roll_rate_tags
        , a.snapshot_date_mes_ref
        , a.snapshot_date_mes_ref_m1

    FROM base_rollrate AS a

)
