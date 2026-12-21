CREATE OR REPLACE TABLE dev.credit_collections.agg_loan_portfolio_monthly_rollrate
TBLPROPERTIES (
    'retention_days' = '1' -- ou 'ttl' = '1', 'dias_expiracao' = '-1', etc.
) AS (

    WITH foto_mensal AS (

        SELECT
              CAST(DATE_FORMAT(snapshot_date, 'yyyyMM') AS INT) AS mes_ref
            , CAST(DATE_FORMAT(ADD_MONTHS(snapshot_date, -1), 'yyyyMM') AS INT) AS mes_ref_m1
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
        QUALIFY ROW_NUMBER() OVER (PARTITION BY contract_id, TRUNC(snapshot_date, 'MM') ORDER BY snapshot_date DESC) = 1
            AND outstanding_amount > 0
            AND user_id IS NOT NULL

    ),
    base_rollrate AS (

        SELECT
              m0.mes_ref
            , m0.user_id
            , m0.contract_id
            , CASE WHEN m0.mes_ref = m0.mes_originacao THEN 1 ELSE 0 END AS flag_originacao_mes_ref
            , CASE WHEN m0.mes_ref = m0.mes_originacao AND (m0.due_days >= 1 AND m0.due_days <= 30) THEN 1 ELSE 0 END AS flag_rolagem_originacao
            , m0.creation_cohort
            , m0.mes_originacao
            , m0.due_days                                                AS due_days_mes_ref
            , CASE WHEN m0.due_days IS NULL OR m0.due_days <= 0 THEN 'current'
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
            , CASE WHEN m1.due_days IS NULL OR m1.due_days <= 0 THEN 'current'
                   WHEN m1.due_days <= 30 THEN '1-30'
                   WHEN m1.due_days <= 60 THEN '31-60'
                   WHEN m1.due_days <= 90 THEN '61-90'
                   WHEN m1.due_days <= 120 THEN '91-120'
                   WHEN m1.due_days <= 150 THEN '121-150'
                   WHEN m1.due_days <= 180 THEN '151-180'
                   ELSE '>180 (wo)'
              END                                                        AS bucket_mes_ref_m1
            , m1.outstanding_amount                                      AS outstanding_amount_mes_ref_m1
            , m0.snapshot_date
        FROM foto_mensal AS m0
        LEFT JOIN foto_mensal AS m1 ON m0.contract_id = m1.contract_id AND m0.mes_ref_m1 = m1.mes_ref
        WHERE 1=1
          AND m0.snapshot_date >= ADD_MONTHS(TRUNC(CURRENT_DATE(), 'MM'), -3)

    )

    SELECT
          a.*
        , CASE WHEN bucket_mes_ref_m1 = 'current' AND bucket_mes_ref = '1-30'     THEN 'current_to_1-30'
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
          END AS roll_rate
    FROM base_rollrate AS a

)