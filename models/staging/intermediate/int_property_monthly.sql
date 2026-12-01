
WITH reporting_months AS (

    -- Generate monthly reporting periods
    -- Starting January 2026 through current month

    SELECT
        DATEADD(
            MONTH,
            SEQ4(),
            '2026-01-01'::DATE
        )::DATE AS REPORT_MONTH

    FROM TABLE(GENERATOR(ROWCOUNT => 120))

    WHERE DATEADD(
        MONTH,
        SEQ4(),
        '2026-01-01'::DATE
    )::DATE <= DATE_TRUNC('MONTH', CURRENT_DATE())

),

month_ends AS (

    SELECT
        REPORT_MONTH,
        LAST_DAY(REPORT_MONTH) AS MONTH_END

    FROM reporting_months

),

active_properties AS (

    SELECT
        PROPERTY_ID,
        ADDRESS,
        CITY,
        ZIP_CODE,
        MARKET,
        BEDROOMS,
        SQFT,
        FUND,
        ACQUISITION_DATE

    FROM {{ ref('stg_properties') }}

    WHERE STATUS = 'ACTIVE'

),

property_months AS (

    -- Create one record for each active property per month

    SELECT
        p.PROPERTY_ID,
        p.ADDRESS,
        p.CITY,
        p.ZIP_CODE,
        p.MARKET,
        p.BEDROOMS,
        p.SQFT,
        p.FUND,
        p.ACQUISITION_DATE,

        m.REPORT_MONTH,
        m.MONTH_END

    FROM active_properties p

    CROSS JOIN month_ends m

    WHERE p.ACQUISITION_DATE <= m.MONTH_END

),

active_lease_candidates AS (

    -- Identify leases active on the last day of each month

    SELECT
        pm.PROPERTY_ID,
        pm.REPORT_MONTH,
        pm.MONTH_END,

        l.LEASE_ID,
        l.LEASE_START,
        l.LEASE_END,
        l.MOVE_OUT_DATE,
        l.MONTHLY_RENT,

        COUNT(*) OVER (
            PARTITION BY
                pm.PROPERTY_ID,
                pm.REPORT_MONTH
        ) AS ACTIVE_LEASE_COUNT,

        ROW_NUMBER() OVER (
            PARTITION BY
                pm.PROPERTY_ID,
                pm.REPORT_MONTH
            ORDER BY
                l.LEASE_START DESC,
                l.LEASE_ID DESC
        ) AS LEASE_RANK

    FROM property_months pm

    INNER JOIN {{ ref('stg_leases') }} l

        ON pm.PROPERTY_ID = l.PROPERTY_ID

        AND l.LEASE_START <= pm.MONTH_END

        AND (
            l.LEASE_END IS NULL
            OR l.LEASE_END >= pm.MONTH_END
        )

        AND (
            l.MOVE_OUT_DATE IS NULL
            OR l.MOVE_OUT_DATE > pm.MONTH_END
        )

),

selected_leases AS (

    -- Keep one lease per property per month.
    -- Also retain the count to identify overlapping leases.

    SELECT
        PROPERTY_ID,
        REPORT_MONTH,
        LEASE_ID,
        MONTHLY_RENT,
        ACTIVE_LEASE_COUNT

    FROM active_lease_candidates

    WHERE LEASE_RANK = 1

),

final AS (

    SELECT
        pm.PROPERTY_ID,
        pm.ADDRESS,
        pm.CITY,
        pm.ZIP_CODE,
        pm.MARKET,
        pm.BEDROOMS,
        pm.SQFT,
        pm.FUND,
        pm.ACQUISITION_DATE,

        pm.REPORT_MONTH,
        pm.MONTH_END,

        sl.LEASE_ID,

        COALESCE(
            sl.ACTIVE_LEASE_COUNT,
            0
        ) AS ACTIVE_LEASE_COUNT,

        CASE
            WHEN sl.LEASE_ID IS NOT NULL THEN TRUE
            ELSE FALSE
        END AS IS_OCCUPIED,

        sl.MONTHLY_RENT AS IN_PLACE_RENT,

        ri.MARKET_RENT,
        ri.VACANCY_RATE,

        CASE
            WHEN sl.LEASE_ID IS NOT NULL
                 AND ri.MARKET_RENT IS NOT NULL
            THEN TRUE
            ELSE FALSE
        END AS MARKET_DATA_MATCHED,

        CASE
            WHEN sl.LEASE_ID IS NOT NULL
                 AND ri.MARKET_RENT IS NOT NULL
            THEN ri.MARKET_RENT - sl.MONTHLY_RENT
            ELSE NULL
        END AS LOSS_TO_LEASE,

        CASE
            WHEN sl.LEASE_ID IS NOT NULL
                 AND ri.MARKET_RENT > 0
            THEN
                (ri.MARKET_RENT - sl.MONTHLY_RENT)
                / ri.MARKET_RENT
            ELSE NULL
        END AS BELOW_MARKET_PCT,

        CASE
            WHEN sl.LEASE_ID IS NOT NULL
                 AND ri.MARKET_RENT > 0
                 AND (ri.MARKET_RENT - sl.MONTHLY_RENT)
                     / ri.MARKET_RENT > 0.05
            THEN TRUE
            ELSE FALSE
        END AS IS_BELOW_MARKET_5_PCT

    FROM property_months pm

    LEFT JOIN selected_leases sl

        ON pm.PROPERTY_ID = sl.PROPERTY_ID
        AND pm.REPORT_MONTH = sl.REPORT_MONTH

    LEFT JOIN {{ ref('stg_rent_index') }} ri

        ON pm.ZIP_CODE = ri.ZIP_CODE
        AND pm.BEDROOMS = ri.BEDROOMS
        AND pm.REPORT_MONTH = ri.REPORT_MONTH

        AND sl.LEASE_ID IS NOT NULL

)

SELECT *
FROM final
