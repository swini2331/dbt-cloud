
WITH property_data AS (

    SELECT *
    FROM {{ ref('int_property_monthly') }}

),

monthly_summary AS (

    SELECT
        REPORT_MONTH,
        MARKET,
        FUND,

        COUNT(DISTINCT PROPERTY_ID) AS TOTAL_HOMES,

        COUNT(DISTINCT CASE
            WHEN IS_OCCUPIED = TRUE
            THEN PROPERTY_ID
        END) AS OCCUPIED_HOMES,

        COUNT(DISTINCT CASE
            WHEN IS_OCCUPIED = FALSE
            THEN PROPERTY_ID
        END) AS VACANT_HOMES,

        ROUND(
            OCCUPIED_HOMES * 100.0
            / NULLIF(TOTAL_HOMES, 0),
            2
        ) AS OCCUPANCY_PCT,

        ROUND(
            AVG(CASE
                WHEN IS_OCCUPIED = TRUE
                THEN IN_PLACE_RENT
            END), 2
        ) AS AVG_IN_PLACE_RENT,

        ROUND(
            AVG(CASE
                WHEN IS_OCCUPIED = TRUE
                 AND MARKET_DATA_MATCHED = TRUE
                THEN MARKET_RENT
            END), 2
        ) AS AVG_MARKET_RENT,

        COUNT(DISTINCT CASE
            WHEN IS_OCCUPIED = TRUE
             AND MARKET_DATA_MATCHED = TRUE
            THEN PROPERTY_ID
        END) AS MATCHED_HOMES,

        SUM(CASE
            WHEN IS_OCCUPIED = TRUE
             AND MARKET_DATA_MATCHED = TRUE
            THEN LOSS_TO_LEASE
            ELSE 0
        END) AS TOTAL_LOSS_TO_LEASE,

        SUM(CASE
            WHEN IS_OCCUPIED = TRUE
             AND MARKET_DATA_MATCHED = TRUE
            THEN MARKET_RENT
            ELSE 0
        END) AS TOTAL_MARKET_RENT

    FROM property_data

    GROUP BY
        REPORT_MONTH,
        MARKET,
        FUND

)

SELECT
    *,
    ROUND(
        TOTAL_LOSS_TO_LEASE
        / NULLIF(TOTAL_MARKET_RENT, 0) * 100,
        2
    ) AS LOSS_TO_LEASE_PCT

FROM monthly_summary
