CREATE OR REPLACE TABLE dev.credit_collections.agg_collections_digital_actions_user_daily
TBLPROPERTIES (
    'retention_days' = '1' -- ou 'ttl' = '1', 'dias_expiracao' = '-1', etc.
) AS (

    WITH base_push_email AS (

        SELECT
              create_date
            , user_id
            , journey_id
            , CASE WHEN LOWER(campaign_channel) LIKE '%push%' THEN 'Push'
                   WHEN LOWER(campaign_channel) LIKE '%email%' THEN 'Email'
                   WHEN LOWER(campaign_channel) LIKE '%web%' THEN 'Webhook'
                   ELSE 'Outro'
              END AS campaign_channel
            , CASE WHEN LOWER(event_name) LIKE '%sent%' THEN 'Sent'
                   WHEN LOWER(event_name) LIKE '%clicked%' THEN 'Clicked'
                   WHEN LOWER(event_name) LIKE '%viewed%' THEN 'Viewed'
                   ELSE 'Outro'
              END AS event_name
        FROM prod.rel.crm_campaign
        WHERE 1=1
          AND ( campaign_name LIKE 'COL%RECURR%D-%'
             OR TRY_CAST(journey_id AS BIGINT) IN (1045, 1078, 1074)
             OR campaign_labels IN ('[cobrancarp]', '[collections]')
          )
          AND event_name NOT IN ('Notification Failed', 'Channel Unsubscribed')
          AND create_date >= '2026-09-01'


    ),
    norm_base_push_email AS (

        SELECT
              create_date
            , user_id
            , COUNT(DISTINCT campaign_channel) AS qtd_canais_acionamento
            -- Nestre trecho preciso colocar como SENT, todo LOG cujo STATUS eh Clicked ou Viewed
            , SUM(CASE WHEN campaign_channel = 'Push' AND event_name IN ('Sent','Clicked', 'Viewed') THEN 1 ELSE 0 END) AS qtd_push_sent
            , SUM(CASE WHEN campaign_channel = 'Email' AND event_name IN ('Sent','Clicked', 'Viewed') THEN 1 ELSE 0 END) AS qtd_email_sent
            , SUM(CASE WHEN campaign_channel = 'Webhook' AND event_name IN ('Sent','Clicked', 'Viewed') THEN 1 ELSE 0 END) AS qtd_webhook_sent
            , SUM(CASE WHEN campaign_channel = 'Push' AND event_name IN ('Clicked', 'Viewed') THEN 1 ELSE 0 END) AS qtd_push_optin
            , SUM(CASE WHEN campaign_channel = 'Email' AND event_name IN ('Clicked', 'Viewed') THEN 1 ELSE 0 END) AS qtd_email_optin
            , SUM(CASE WHEN campaign_channel = 'Webhook' AND event_name IN ('Clicked', 'Viewed') THEN 1 ELSE 0 END) AS qtd_webhook_optin
        FROM base_push_email
        WHERE 1=1
        GROUP BY ALL

    ),
    base_whatsapp AS (

        -- starting_cause = 'Organic',  'WhatsAppTemplate' (funciona como canal distinto)
        -- Esta base ja restorna apeans journey de collections
        -- Eventos organicos do Whatsap devem contar como cobertura da carteira e nao contar como spin nem optin

        SELECT
              CAST(DATE_FORMAT(session_creation_time, 'yyyyMM') AS INT) AS mes_ref
            , CAST(session_creation_time AS DATE)                       AS create_date
            , user_id
            , 1                                                         AS qtd_canais_acionamento
            , SUM(CASE WHEN is_sent = TRUE OR is_delivered = TRUE THEN 1 ELSE 0 END) AS qtd_whatsapp_sent
            , SUM(CASE WHEN is_sent = FALSE AND starting_cause = 'Organic' THEN 1 ELSE 0 END) AS qtd_whatsapp_organic
            , SUM(CASE WHEN (is_read = TRUE OR is_clicked = TRUE) AND starting_cause = 'WhatsAppTemplate' THEN 1 ELSE 0 END) AS qtd_whatsapp_optin
        FROM dev.credit_collections.wa_collections_sessions
        WHERE 1=1
          AND session_creation_time >= '2026-09-01'
        GROUP BY ALL

    ),
    bases_unificada AS (

        SELECT
              CAST(DATE_FORMAT(create_date, 'yyyyMM') AS INT) AS mes_ref
            , CAST(create_date AS DATE)                       AS create_date
            , TRY_CAST(user_id AS INT)                        AS user_id
            , qtd_canais_acionamento
            , qtd_push_sent
            , qtd_email_sent
            , qtd_webhook_sent
            , 0                                               AS qtd_whatsapp_sent
            , 0                                               AS qtd_whatsapp_organic
            , qtd_push_optin
            , qtd_email_optin
            , qtd_webhook_optin
            , 0                                               AS qtd_whatsapp_optin
        FROM norm_base_push_email

        UNION ALL

        SELECT
              mes_ref
            , create_date
            , user_id
            , qtd_canais_acionamento
            , 0 AS qtd_push_sent
            , 0 AS qtd_email_sent
            , 0 AS qtd_webhook_sent
            , qtd_whatsapp_sent
            , qtd_whatsapp_organic
            , 0 AS qtd_push_optin
            , 0 AS qtd_email_optin
            , 0 AS qtd_webhook_optin
            , qtd_whatsapp_optin
        FROM base_whatsapp

    )

    SELECT
          mes_ref
        , create_date
        , user_id
        , SUM(qtd_canais_acionamento) AS qtd_canais_acionamento
        , SUM(qtd_push_sent)          AS qtd_push_sent
        , SUM(qtd_email_sent)         AS qtd_email_sent
        , SUM(qtd_webhook_sent)       AS qtd_webhook_sent
        , SUM(qtd_whatsapp_sent)      AS qtd_whatsapp_sent
        , SUM(qtd_whatsapp_organic)   AS qtd_whatsapp_organic
        , SUM(qtd_push_optin)         AS qtd_push_optin
        , SUM(qtd_email_optin)        AS qtd_email_optin
        , SUM(qtd_webhook_optin)      AS qtd_webhook_optin
        , SUM(qtd_whatsapp_optin)     AS qtd_whatsapp_optin
    FROM bases_unificada
    GROUP BY ALL

)
