CREATE OR REPLACE TABLE dev.credit_collections.snap_loan_portfolio_user_monthly
TBLPROPERTIES (
    'retention_days' = '1' -- ou 'ttl' = '1', 'dias_expiracao' = '-1', etc.
) AS (

    WITH base AS (

        SELECT
              p.snapshot_date
            , CAST(DATE_FORMAT(p.snapshot_date, 'yyyyMM') AS INT) AS mes_ref
            , p.user_id
            , p.entity
            , p.contract_id
            , p.due_days
            , p.outstanding_amount
            , p.user_classification
            , p.creation_cohort
        FROM prod.credit_collections.snap_loan_unified_portfolio AS p
        WHERE 1=1
          AND p.snapshot_date >= '2026-09-01'
          AND p.outstanding_amount > 0
          AND p.user_id IS NOT NULL

    ),
    classificacao_usuario AS (

        -- Avaliar se faz sentido adicionar classificacao ini e last
        SELECT
              user_id
            , mes_ref
            , MAX_BY(user_classification, creation_cohort) AS user_classification
        FROM base
        GROUP BY ALL

    ),
    status_inicial_mes AS (

        SELECT
              user_id
            , mes_ref
            , MAX(due_days)               AS dias_atraso_ini
            , COUNT(DISTINCT contract_id) AS qtd_contratos_unicos_ini
            , COUNT_IF(due_days > 0)      AS qtd_contratos_unicos_vencidos_ini
            , SUM(outstanding_amount)     AS outstanding_amount_ini
        FROM (

            SELECT
                  user_id
                , mes_ref
                , due_days
                , contract_id
                , outstanding_amount
            FROM base
            -- RANK mantem todos os contratos do primeiro snapshot do mes
            QUALIFY RANK() OVER (
                PARTITION BY mes_ref, user_id
                ORDER BY snapshot_date ASC
            ) = 1

        )
        GROUP BY ALL

    ),
    status_final_mes AS (

        SELECT
              user_id
            , mes_ref
            , MAX(due_days)               AS dias_atraso_last
            , COUNT(DISTINCT contract_id) AS qtd_contratos_unicos_last
            , COUNT_IF(due_days > 0)      AS qtd_contratos_unicos_vencidos_last
            , SUM(outstanding_amount)     AS outstanding_amount_last
        FROM (

            SELECT
                  user_id
                , mes_ref
                , due_days
                , contract_id
                , outstanding_amount
            FROM base
            -- RANK mantem todos os contratos do ultimo snapshot do mes
            QUALIFY RANK() OVER (
                PARTITION BY mes_ref, user_id
                ORDER BY snapshot_date DESC
            ) = 1

        )
        GROUP BY ALL

    ),
    pior_cenario_mes AS (

        SELECT
              user_id
            , mes_ref
            , MAX(max_due_days_contrato)          AS dias_atraso_worst
            , COUNT(DISTINCT contract_id)         AS qtd_contratos_unicos_worst
            , COUNT_IF(max_due_days_contrato > 0) AS qtd_contratos_unicos_vencidos_worst
            , SUM(max_outstanding_contrato)       AS outstanding_amount_worst
        FROM (

            -- Visao do mes inteiro, 1 linha por contrato:
            --   pior atraso que o contrato atingiu no mes
            --   maior saldo que o contrato teve no mes (mantem no denominador o valor que depois foi pago/liquidado)
            SELECT
                  user_id
                , mes_ref
                , contract_id
                , MAX(due_days)           AS max_due_days_contrato
                , MAX(outstanding_amount) AS max_outstanding_contrato
            FROM base
            GROUP BY ALL

        )
        GROUP BY ALL

    ),
    cliente_mes AS (

        -- Consolidacao 1:1 Cliente x Mes, partindo de classificacao_usuario
        SELECT
              c.mes_ref
            , c.user_id
            , c.user_classification

            -- Inicio do mes
            , i.dias_atraso_ini
            , i.qtd_contratos_unicos_ini
            , i.qtd_contratos_unicos_vencidos_ini
            , i.outstanding_amount_ini

            -- Fim do mes
            , l.dias_atraso_last
            , l.qtd_contratos_unicos_last
            , l.qtd_contratos_unicos_vencidos_last
            , l.outstanding_amount_last

            -- Pior cenario do mes
            , w.dias_atraso_worst
            , w.qtd_contratos_unicos_worst
            , w.qtd_contratos_unicos_vencidos_worst
            , w.outstanding_amount_worst
        FROM classificacao_usuario AS c
        LEFT JOIN status_inicial_mes AS i ON i.user_id = c.user_id AND i.mes_ref = c.mes_ref
        LEFT JOIN status_final_mes AS l ON l.user_id = c.user_id AND l.mes_ref = c.mes_ref
        LEFT JOIN pior_cenario_mes AS w ON w.user_id = c.user_id AND w.mes_ref = c.mes_ref

    )

    SELECT
          mes_ref
        , CAST(user_id AS INT)                               AS user_id
        , COALESCE(user_classification, 'sem_classificacao') AS user_classification
        , dias_atraso_ini
        , CASE WHEN dias_atraso_ini IS NULL OR dias_atraso_ini <= 0 THEN 'Em dia'
               WHEN dias_atraso_ini <= 30  THEN '1-30'
               WHEN dias_atraso_ini <= 60  THEN '31-60'
               WHEN dias_atraso_ini <= 90  THEN '61-90'
               WHEN dias_atraso_ini <= 120 THEN '91-120'
               WHEN dias_atraso_ini <= 150 THEN '121-150'
               WHEN dias_atraso_ini <= 180 THEN '151-180'
               ELSE '>180 (wo)'
          END                                                AS bucket_ini
        , qtd_contratos_unicos_ini
        , qtd_contratos_unicos_vencidos_ini
        , outstanding_amount_ini

        , dias_atraso_last
        , CASE WHEN dias_atraso_last IS NULL OR dias_atraso_last <= 0 THEN 'Em dia'
               WHEN dias_atraso_last <= 30  THEN '1-30'
               WHEN dias_atraso_last <= 60  THEN '31-60'
               WHEN dias_atraso_last <= 90  THEN '61-90'
               WHEN dias_atraso_last <= 120 THEN '91-120'
               WHEN dias_atraso_last <= 150 THEN '121-150'
               WHEN dias_atraso_last <= 180 THEN '151-180'
               ELSE '>180 (wo)'
          END                                                AS bucket_last
        , qtd_contratos_unicos_last
        , qtd_contratos_unicos_vencidos_last
        , outstanding_amount_last

        , dias_atraso_worst
        , CASE WHEN dias_atraso_worst IS NULL OR dias_atraso_worst <= 0 THEN 'Em dia'
               WHEN dias_atraso_worst <= 30  THEN '1-30'
               WHEN dias_atraso_worst <= 60  THEN '31-60'
               WHEN dias_atraso_worst <= 90  THEN '61-90'
               WHEN dias_atraso_worst <= 120 THEN '91-120'
               WHEN dias_atraso_worst <= 150 THEN '121-150'
               WHEN dias_atraso_worst <= 180 THEN '151-180'
               ELSE '>180 (wo)'
          END                                                AS bucket_worst
        , qtd_contratos_unicos_worst
        , qtd_contratos_unicos_vencidos_worst
        , outstanding_amount_worst
    FROM cliente_mes

)
