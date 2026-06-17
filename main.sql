use final;


-- -------------------------------------1-----------------------------------------------------------


-- Disable safe updates temporarily to allow bulk column updates
SET SQL_SAFE_UPDATES = 0;

-- 1. Convert MARUTI table
UPDATE Copy_of_maruti 
SET Date = STR_TO_DATE(Date, '%d-%m-%Y');

ALTER TABLE Copy_of_maruti 
MODIFY COLUMN Date DATETIME;


-- 2. Convert ULTRACEMCO table
UPDATE Copy_of_ultracemco 
SET Date = STR_TO_DATE(Date, '%d-%m-%Y');

ALTER TABLE Copy_of_ultracemco 
MODIFY COLUMN Date DATETIME;


-- 3. Convert NESTLEIND table
UPDATE Copy_of_NESTLEIND 
SET Date = STR_TO_DATE(Date, '%d-%m-%Y');

ALTER TABLE Copy_of_NESTLEIND 
MODIFY COLUMN Date DATETIME;

-- Re-enable safe updates
SET SQL_SAFE_UPDATES = 1;

-- -------------------------------------2-----------------------------------------------------------
SELECT 
    Date, 
    High, 
    Low, 
    ROUND(((High - Low) / Low) * 100, 2) AS High_Low_Diff_Percent
FROM Copy_of_ultracemco
WHERE ((High - Low) / Low) * 100 > 5
ORDER BY Date ASC;


-- -------------------------------------3-----------------------------------------------------------
SELECT 
    YEAR(Date) AS Traded_Year,
    MONTH(Date) AS Traded_Month,
    DATE_FORMAT(Date, '%Y-%m') AS Label_Period,
    'MARUTI' AS Stock_Symbol,
    ROUND(AVG(Volume), 0) AS Avg_Daily_Volume,
    SUM(Volume) AS Total_Volume
FROM Copy_of_maruti
GROUP BY YEAR(Date), MONTH(Date), DATE_FORMAT(Date, '%Y-%m')

UNION ALL

SELECT 
    YEAR(Date) AS Traded_Year,
    MONTH(Date) AS Traded_Month,
    DATE_FORMAT(Date, '%Y-%m') AS Label_Period,
    'ULTRACEMCO' AS Stock_Symbol,
    ROUND(AVG(Volume), 0) AS Avg_Daily_Volume,
    SUM(Volume) AS Total_Volume
FROM Copy_of_ultracemco
GROUP BY YEAR(Date), MONTH(Date), DATE_FORMAT(Date, '%Y-%m')

UNION ALL

SELECT 
    YEAR(Date) AS Traded_Year,
    MONTH(Date) AS Traded_Month,
    DATE_FORMAT(Date, '%Y-%m') AS Label_Period,
    'NESTLEIND' AS Stock_Symbol,
    ROUND(AVG(Volume), 2) AS Avg_Daily_Volume,
    SUM(Volume) AS Total_Volume
FROM Copy_of_NESTLEIND
GROUP BY YEAR(Date), MONTH(Date), DATE_FORMAT(Date, '%Y-%m')

ORDER BY Stock_Symbol, Traded_Year, Traded_Month;


-- -------------------------------------4-----------------------------------------------------------
SELECT 
    YEAR(Date) AS Traded_Year,
    MONTH(Date) AS Traded_Month,
    DATE_FORMAT(Date, '%Y-%m') AS Label_Period,
    'MARUTI' AS Stock_Symbol,
    ROUND(AVG(((Close - Open) / Open) * 100), 2) AS Avg_Intraday_Return_Percent
FROM Copy_of_maruti
GROUP BY YEAR(Date), MONTH(Date), DATE_FORMAT(Date, '%Y-%m')

UNION ALL

SELECT 
    YEAR(Date) AS Traded_Year,
    MONTH(Date) AS Traded_Month,
    DATE_FORMAT(Date, '%Y-%m') AS Label_Period,
    'ULTRACEMCO' AS Stock_Symbol,
    ROUND(AVG(((Close - Open) / Open) * 100), 2) AS Avg_Intraday_Return_Percent
FROM Copy_of_ultracemco
GROUP BY YEAR(Date), MONTH(Date), DATE_FORMAT(Date, '%Y-%m')

UNION ALL

SELECT 
    YEAR(Date) AS Traded_Year,
    MONTH(Date) AS Traded_Month,
    DATE_FORMAT(Date, '%Y-%m') AS Label_Period,
    'NESTLEIND' AS Stock_Symbol,
    ROUND(AVG(((Close - Open) / Open) * 100), 2) AS Avg_Intraday_Return_Percent
FROM Copy_of_NESTLEIND
GROUP BY YEAR(Date), MONTH(Date), DATE_FORMAT(Date, '%Y-%m')

ORDER BY Stock_Symbol, Traded_Year, Traded_Month;


-- -------------------------------------5-----------------------------------------------------------
WITH MonthlyPrices AS (
    SELECT 
        'MARUTI' AS Stock_Symbol,
        Date,
        YEAR(Date) AS Traded_Year,
        MONTH(Date) AS Traded_Month,
        DATE_FORMAT(Date, '%Y-%m') AS Label_Period,
        FIRST_VALUE(Close) OVER(PARTITION BY YEAR(Date), MONTH(Date) ORDER BY Date ASC) AS Month_Start_Price,
        FIRST_VALUE(Close) OVER(PARTITION BY YEAR(Date), MONTH(Date) ORDER BY Date DESC) AS Month_End_Price
    FROM Copy_of_maruti

    UNION ALL

    SELECT 
        'ULTRACEMCO' AS Stock_Symbol,
        Date,
        YEAR(Date) AS Traded_Year,
        MONTH(Date) AS Traded_Month,
        DATE_FORMAT(Date, '%Y-%m') AS Label_Period,
        FIRST_VALUE(Close) OVER(PARTITION BY YEAR(Date), MONTH(Date) ORDER BY Date ASC) AS Month_Start_Price,
        FIRST_VALUE(Close) OVER(PARTITION BY YEAR(Date), MONTH(Date) ORDER BY Date DESC) AS Month_End_Price
    FROM Copy_of_ultracemco

    UNION ALL

    SELECT 
        'NESTLEIND' AS Stock_Symbol,
        Date,
        YEAR(Date) AS Traded_Year,
        MONTH(Date) AS Traded_Month,
        DATE_FORMAT(Date, '%Y-%m') AS Label_Period,
        FIRST_VALUE(Close) OVER(PARTITION BY YEAR(Date), MONTH(Date) ORDER BY Date ASC) AS Month_Start_Price,
        FIRST_VALUE(Close) OVER(PARTITION BY YEAR(Date), MONTH(Date) ORDER BY Date DESC) AS Month_End_Price
    FROM Copy_of_NESTLEIND
),
UniqueMonthlyGrowth AS (
    SELECT DISTINCT 
        Stock_Symbol,
        Traded_Year,
        Traded_Month,
        Label_Period,
        Month_Start_Price,
        Month_End_Price,
        ROUND(((Month_End_Price - Month_Start_Price) / Month_Start_Price) * 100, 2) AS Monthly_Growth_Percent
    FROM MonthlyPrices
)
SELECT * 
FROM UniqueMonthlyGrowth
ORDER BY Stock_Symbol, Traded_Year, Traded_Month;


-- -------------------------------------6-----------------------------------------------------------
WITH Combined_Stocks AS (
    SELECT 'MARUTI' AS Stock_Symbol, Date, Close FROM Copy_of_maruti
    UNION ALL
    SELECT 'ULTRACEMCO' AS Stock_Symbol, Date, Close FROM Copy_of_ultracemco
    UNION ALL
    SELECT 'NESTLEIND' AS Stock_Symbol, Date, Close FROM Copy_of_NESTLEIND
),
RunningPeaks AS (
    SELECT 
        Stock_Symbol, 
        Date, 
        Close,
        -- Track the highest price seen up to the current day for each stock
        MAX(Close) OVER (
            PARTITION BY Stock_Symbol 
            ORDER BY Date ASC 
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS Peak_Price
    FROM Combined_Stocks
),
DailyDrawdowns AS (
    SELECT 
        Stock_Symbol,
        Date,
        Close,
        Peak_Price,
        -- Calculate percentage drop from the highest peak
        ((Peak_Price - Close) / Peak_Price) * 100 AS Drawdown_Percent
    FROM RunningPeaks
),
MaxDrawdowns AS (
    SELECT 
        Stock_Symbol,
        ROUND(MAX(Drawdown_Percent), 2) AS Max_Drawdown_Percentage
    FROM DailyDrawdowns
    GROUP BY Stock_Symbol
)
SELECT 
    Stock_Symbol,
    Max_Drawdown_Percentage,
    -- Rank them where the highest drawdown percentage gets Rank 1 (worst risk impact)
    RANK() OVER (ORDER BY Max_Drawdown_Percentage DESC) AS Risk_Impact_Rank
FROM MaxDrawdowns;


-- -------------------------------------7-----------------------------------------------------------
WITH StockBounds AS (
    SELECT 
        'MARUTI' AS Stock_Symbol,
        MIN(Date) AS Start_Date,
        MAX(Date) AS End_Date,
        (SELECT Close FROM Copy_of_maruti ORDER BY Date ASC LIMIT 1) AS Start_Price,
        (SELECT Close FROM Copy_of_maruti ORDER BY Date DESC LIMIT 1) AS End_Price
    FROM Copy_of_maruti

    UNION ALL

    SELECT 
        'ULTRACEMCO' AS Stock_Symbol,
        MIN(Date) AS Start_Date,
        MAX(Date) AS End_Date,
        (SELECT Close FROM Copy_of_ultracemco ORDER BY Date ASC LIMIT 1) AS Start_Price,
        (SELECT Close FROM Copy_of_ultracemco ORDER BY Date DESC LIMIT 1) AS End_Price
    FROM Copy_of_ultracemco

    UNION ALL

    SELECT 
        'NESTLEIND' AS Stock_Symbol,
        MIN(Date) AS Start_Date,
        MAX(Date) AS End_Date,
        (SELECT Close FROM Copy_of_NESTLEIND ORDER BY Date ASC LIMIT 1) AS Start_Price,
        (SELECT Close FROM Copy_of_NESTLEIND ORDER BY Date DESC LIMIT 1) AS End_Price
    FROM Copy_of_NESTLEIND
)
SELECT 
    Stock_Symbol,
    Start_Price,
    End_Price,
    ROUND(DATEDIFF(End_Date, Start_Date) / 365.25, 2) AS Total_Years,
    -- Formula: ((End_Price / Start_Price) ^ (1 / Years) - 1) * 100
    ROUND((POW(End_Price / Start_Price, 1 / (DATEDIFF(End_Date, Start_Date) / 365.25)) - 1) * 100, 2) AS CAGR_Percentage
FROM StockBounds;


-- -------------------------------------8-----------------------------------------------------------
SELECT 
    Date, 
    Open, 
    Close, 
    ROUND(((Close - Open) / Open) * 100, 2) AS Intraday_Gain_Percent
FROM Copy_of_ultracemco
WHERE ((Close - Open) / Open) * 100 > 10
ORDER BY Date ASC;


-- -------------------------------------9-----------------------------------------------------------
WITH Combined_Volatility AS (
    SELECT 
        'MARUTI' AS Stock_Symbol,
        AVG(High - Low) AS Avg_Daily_Spread
    FROM Copy_of_maruti

    UNION ALL

    SELECT 
        'ULTRACEMCO' AS Stock_Symbol,
        AVG(High - Low) AS Avg_Daily_Spread
    FROM Copy_of_ultracemco

    UNION ALL

    SELECT 
        'NESTLEIND' AS Stock_Symbol,
        AVG(High - Low) AS Avg_Daily_Spread
    FROM Copy_of_NESTLEIND
)
SELECT 
    Stock_Symbol,
    ROUND(Avg_Daily_Spread, 2) AS Avg_Daily_Spread,
    RANK() OVER (ORDER BY Avg_Daily_Spread DESC) AS Volatility_Rank
FROM Combined_Volatility;


-- -------------------------------------10-----------------------------------------------------------
WITH DailyGains AS (
    SELECT 
        'MARUTI' AS Stock_Symbol,
        Close,
        LAG(Close) OVER (ORDER BY Date) AS Prev_Close
    FROM Copy_of_maruti

    UNION ALL

    SELECT 
        'ULTRACEMCO' AS Stock_Symbol,
        Close,
        LAG(Close) OVER (ORDER BY Date) AS Prev_Close
    FROM Copy_of_ultracemco

    UNION ALL

    SELECT 
        'NESTLEIND' AS Stock_Symbol,
        Close,
        LAG(Close) OVER (ORDER BY Date) AS Prev_Close
    FROM Copy_of_NESTLEIND
)
SELECT 
    Stock_Symbol,
    COUNT(*) AS Days_With_Positive_Growth
FROM DailyGains
WHERE Close > Prev_Close
GROUP BY Stock_Symbol
ORDER BY Days_With_Positive_Growth DESC;

-- ------------------------------------------------------------------------------------------------
-- --------------------------------SUBJECTIVE------------------------------------------------------
-- ------------------------------------------------------------------------------------------------

-- -------------------------------------1-----------------------------------------------------------
SELECT
    YEAR(Date) AS Traded_Year,
    ROUND(AVG(Close), 2) AS Avg_Yearly_Close,
    COUNT(*) AS Trading_Days
FROM Copy_of_maruti
GROUP BY YEAR(Date)
ORDER BY Traded_Year ASC;


-- -------------------------------------2-----------------------------------------------------------
WITH OvernightGaps AS (
    SELECT
        Date,
        Open AS Today_Open,
        LAG(Close) OVER (ORDER BY Date) AS Yesterday_Close
    FROM Copy_of_maruti
)
SELECT
    Date,
    Yesterday_Close,
    Today_Open,
    ROUND(Today_Open - Yesterday_Close, 2) AS Absolute_Gap,
    ROUND(((Today_Open - Yesterday_Close) / Yesterday_Close) * 100, 2) AS Gap_Percentage
FROM OvernightGaps
WHERE Yesterday_Close IS NOT NULL
-- Sort by the absolute magnitude of the gap percentage to surface the most significant days first
ORDER BY ABS(Gap_Percentage) DESC;


-- -------------------------------------3-----------------------------------------------------------
WITH StockBounds AS (
    SELECT 
        'MARUTI' AS Stock_Symbol,
        (SELECT Close FROM Copy_of_maruti ORDER BY Date ASC LIMIT 1) AS Initial_Price,
        (SELECT Close FROM Copy_of_maruti ORDER BY Date DESC LIMIT 1) AS Final_Price
    
    UNION ALL
    
    SELECT 
        'ULTRACEMCO' AS Stock_Symbol,
        (SELECT Close FROM Copy_of_ultracemco ORDER BY Date ASC LIMIT 1) AS Initial_Price,
        (SELECT Close FROM Copy_of_ultracemco ORDER BY Date DESC LIMIT 1) AS Final_Price
    
    UNION ALL
    
    SELECT 
        'NESTLEIND' AS Stock_Symbol,
        (SELECT Close FROM Copy_of_NESTLEIND ORDER BY Date ASC LIMIT 1) AS Initial_Price,
        (SELECT Close FROM Copy_of_NESTLEIND ORDER BY Date DESC LIMIT 1) AS Final_Price
)
SELECT 
    Stock_Symbol,
    Initial_Price,
    Final_Price,
    ROUND(((Final_Price - Initial_Price) / Initial_Price) * 100, 2) AS Lifetime_Growth_Percentage
FROM StockBounds
ORDER BY Lifetime_Growth_Percentage DESC;


-- -------------------------------------4-----------------------------------------------------------
SELECT
    'MARUTI' AS Stock_Symbol, 
    ROUND(STDDEV_SAMP(Close), 2) AS Standard_Deviation_2018
FROM Copy_of_maruti 
WHERE YEAR(Date) = 2018

UNION ALL

SELECT
    'ULTRACEMCO' AS Stock_Symbol, 
    ROUND(STDDEV_SAMP(Close), 2) AS Standard_Deviation_2018
FROM Copy_of_ultracemco 
WHERE YEAR(Date) = 2018

UNION ALL

SELECT
    'NESTLEIND' AS Stock_Symbol, 
    ROUND(STDDEV_SAMP(Close), 2) AS Standard_Deviation_2018
FROM Copy_of_NESTLEIND 
WHERE YEAR(Date) = 2018;




