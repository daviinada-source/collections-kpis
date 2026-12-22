WITH base_rr_consolidado AS (

  SELECT
        mes_ref
      , user_id
      , bucket_mes_ref AS bucket_mes_ref_rr

      -- =========================================================================
      -- BUCKET 1 ('1-30') — NUMERADORES E DENOMINADOR (BASE M-1: 'current')
      -- =========================================================================
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '1-30' THEN outstanding_amount_mes_ref END), 0) AS num_bk1_total
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '1-30' AND roll_rate_tags = 'originou_to_1-30' THEN outstanding_amount_mes_ref END), 0) AS num_bk1_originou_to_1_30
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '1-30' AND roll_rate_tags = 'sem_m1'           THEN outstanding_amount_mes_ref END), 0) AS num_bk1_sem_m1
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '1-30' AND roll_rate_tags = 'current_to_1-30'  THEN outstanding_amount_mes_ref END), 0) AS num_bk1_current_to_1_30
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '1-30' AND roll_rate_tags = '1-30_to_1-30'     THEN outstanding_amount_mes_ref END), 0) AS num_bk1_1_30_to_1_30
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '1-30' AND roll_rate_tags = 'roll_back'        THEN outstanding_amount_mes_ref END), 0) AS num_bk1_roll_back
      , COALESCE(SUM(CASE WHEN bucket_mes_ref_m1 = 'current' THEN outstanding_amount_mes_ref_m1 END), 0) AS den_bk1_current_1_30

      -- =========================================================================
      -- BUCKET 2 ('31-60') — NUMERADORES E DENOMINADOR (BASE M-1: '1-30')
      -- =========================================================================
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '31-60' THEN outstanding_amount_mes_ref END), 0) AS num_bk2_total
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '31-60' AND roll_rate_tags = 'originou_to_31-60' THEN outstanding_amount_mes_ref END), 0) AS num_bk2_originou_to_31_60
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '31-60' AND roll_rate_tags = 'sem_m1'            THEN outstanding_amount_mes_ref END), 0) AS num_bk2_sem_m1
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '31-60' AND roll_rate_tags = '1-30_to_31-60'     THEN outstanding_amount_mes_ref END), 0) AS num_bk2_1_30_to_31_60
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '31-60' AND roll_rate_tags = '31-60_to_31-60'    THEN outstanding_amount_mes_ref END), 0) AS num_bk2_31_60_to_31_60
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '31-60' AND roll_rate_tags = 'roll_back'         THEN outstanding_amount_mes_ref END), 0) AS num_bk2_roll_back
      , COALESCE(SUM(CASE WHEN bucket_mes_ref_m1 = '1-30' THEN outstanding_amount_mes_ref_m1 END), 0) AS den_bk2_1_30_31_60

      -- =========================================================================
      -- BUCKET 3 ('61-90') — NUMERADORES E DENOMINADOR (BASE M-1: '31-60')
      -- =========================================================================
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '61-90' THEN outstanding_amount_mes_ref END), 0) AS num_bk3_total
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '61-90' AND roll_rate_tags = 'originou_to_61-90' THEN outstanding_amount_mes_ref END), 0) AS num_bk3_originou_to_61_90
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '61-90' AND roll_rate_tags = 'sem_m1'            THEN outstanding_amount_mes_ref END), 0) AS num_bk3_sem_m1
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '61-90' AND roll_rate_tags = '31-60_to_61-90'    THEN outstanding_amount_mes_ref END), 0) AS num_bk3_31_60_to_61_90
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '61-90' AND roll_rate_tags = '61-90_to_61-90'    THEN outstanding_amount_mes_ref END), 0) AS num_bk3_61_90_to_61_90
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '61-90' AND roll_rate_tags = 'roll_back'         THEN outstanding_amount_mes_ref END), 0) AS num_bk3_roll_back
      , COALESCE(SUM(CASE WHEN bucket_mes_ref_m1 = '31-60' THEN outstanding_amount_mes_ref_m1 END), 0) AS den_bk3_31_60_61_90

      -- =========================================================================
      -- BUCKET 4 ('91-120') — NUMERADORES E DENOMINADOR (BASE M-1: '61-90')
      -- =========================================================================
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '91-120' THEN outstanding_amount_mes_ref END), 0) AS num_bk4_total
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '91-120' AND roll_rate_tags = 'originou_to_91-120' THEN outstanding_amount_mes_ref END), 0) AS num_bk4_originou_to_91_120
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '91-120' AND roll_rate_tags = 'sem_m1'             THEN outstanding_amount_mes_ref END), 0) AS num_bk4_sem_m1
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '91-120' AND roll_rate_tags = '61-90_to_91-120'    THEN outstanding_amount_mes_ref END), 0) AS num_bk4_61_90_to_91_120
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '91-120' AND roll_rate_tags = '91-120_to_91-120'   THEN outstanding_amount_mes_ref END), 0) AS num_bk4_91_120_to_91_120
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '91-120' AND roll_rate_tags = 'roll_back'          THEN outstanding_amount_mes_ref END), 0) AS num_bk4_roll_back
      , COALESCE(SUM(CASE WHEN bucket_mes_ref_m1 = '61-90' THEN outstanding_amount_mes_ref_m1 END), 0) AS den_bk4_61_90_91_120

      -- =========================================================================
      -- BUCKET 5 ('121-150') — NUMERADORES E DENOMINADOR (BASE M-1: '91-120')
      -- =========================================================================
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '121-150' THEN outstanding_amount_mes_ref END), 0) AS num_bk5_total
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '121-150' AND roll_rate_tags = 'originou_to_121-150' THEN outstanding_amount_mes_ref END), 0) AS num_bk5_originou_to_121_150
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '121-150' AND roll_rate_tags = 'sem_m1'              THEN outstanding_amount_mes_ref END), 0) AS num_bk5_sem_m1
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '121-150' AND roll_rate_tags = '91-120_to_121-150'   THEN outstanding_amount_mes_ref END), 0) AS num_bk5_91_120_to_121_150
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '121-150' AND roll_rate_tags = '121-150_to_121-150'  THEN outstanding_amount_mes_ref END), 0) AS num_bk5_121_150_to_121_150
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '121-150' AND roll_rate_tags = 'roll_back'           THEN outstanding_amount_mes_ref END), 0) AS num_bk5_roll_back
      , COALESCE(SUM(CASE WHEN bucket_mes_ref_m1 = '91-120' THEN outstanding_amount_mes_ref_m1 END), 0) AS den_bk5_91_120_121_150

      -- =========================================================================
      -- BUCKET 6 ('151-180') — NUMERADORES E DENOMINADOR (BASE M-1: '121-150')
      -- =========================================================================
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '151-180' THEN outstanding_amount_mes_ref END), 0) AS num_bk6_total
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '151-180' AND roll_rate_tags = 'originou_to_151-180' THEN outstanding_amount_mes_ref END), 0) AS num_bk6_originou_to_151_180
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '151-180' AND roll_rate_tags = 'sem_m1'              THEN outstanding_amount_mes_ref END), 0) AS num_bk6_sem_m1
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '151-180' AND roll_rate_tags = '121-150_to_151-180'  THEN outstanding_amount_mes_ref END), 0) AS num_bk6_121_150_to_151_180
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '151-180' AND roll_rate_tags = '151-180_to_151-180'  THEN outstanding_amount_mes_ref END), 0) AS num_bk6_151_180_to_151_180
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '151-180' AND roll_rate_tags = 'roll_back'           THEN outstanding_amount_mes_ref END), 0) AS num_bk6_roll_back
      , COALESCE(SUM(CASE WHEN bucket_mes_ref_m1 = '121-150' THEN outstanding_amount_mes_ref_m1 END), 0) AS den_bk6_121_150_151_180

      -- =========================================================================
      -- WO ('>180 (wo)') — NUMERADORES E DENOMINADORES (M-1: '151-180' E '>180 (wo)')
      -- =========================================================================
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '>180 (wo)' THEN outstanding_amount_mes_ref END), 0) AS num_wo_total
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '>180 (wo)' AND roll_rate_tags = 'originou_to_wo'   THEN outstanding_amount_mes_ref END), 0) AS num_wo_originou_to_wo
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '>180 (wo)' AND roll_rate_tags = 'sem_m1'           THEN outstanding_amount_mes_ref END), 0) AS num_wo_sem_m1
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '>180 (wo)' AND roll_rate_tags = '151-180_to_wo'    THEN outstanding_amount_mes_ref END), 0) AS num_wo_151_180_to_wo
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '>180 (wo)' AND roll_rate_tags = 'wo_to_wo'         THEN outstanding_amount_mes_ref END), 0) AS num_wo_wo_to_wo
      , COALESCE(SUM(CASE WHEN bucket_mes_ref = '>180 (wo)' AND roll_rate_tags = 'roll_back'        THEN outstanding_amount_mes_ref END), 0) AS num_wo_roll_back
      , COALESCE(SUM(CASE WHEN bucket_mes_ref_m1 = '151-180'   THEN outstanding_amount_mes_ref_m1 END), 0) AS den_151_180_acima_180
      , COALESCE(SUM(CASE WHEN bucket_mes_ref_m1 = '>180 (wo)' THEN outstanding_amount_mes_ref_m1 END), 0) AS den_wo_wo

  FROM dev.credit_collections.agg_loan_portfolio_monthly_rollrate
  WHERE 1=1
    --AND mes_ref = 202610
    AND  bucket_mes_ref = '1-30'
  GROUP BY ALL

)
SELECT
        mes_ref
      , bucket_mes_ref_rr
      , SUM(num_bk1_total) AS num_bk1_total
      , SUM(den_bk1_current_1_30) AS den_bk1_current_1_30
      , try_divide( SUM(num_bk1_total), (SUM(den_bk1_current_1_30)) ) AS rr_1_30

FROM base_rr_consolidado
GROUP BY ALL
