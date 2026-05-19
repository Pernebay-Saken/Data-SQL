CREATE DATABASE Customers_transactions;
SET SQL_SAFE_UPDATES = 0;

UPDATE customers
SET Gender = NULL
WHERE Gender = '';

UPDATE customers
SET Age = NULL
WHERE Age = '';
ALTER TABLE Customers MODIFY AGE INT NULL;

CREATE TABLE Transactions (
    date_new DATE,
    Id_check INT,
    ID_client INT,
    Count_products DECIMAL(10,3),
    Sum_payment DECIMAL(10,2)
);

LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\TRANSACTIONS_final.csv"
INTO TABLE Transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

-- =========================================
-- ПРОВЕРКА ДАННЫХ
-- =========================================

SELECT * FROM Customers LIMIT 5;

SELECT * FROM Transactions LIMIT 5;

SELECT COUNT(*) AS customers_count
FROM Customers;

SELECT COUNT(*) AS transactions_count
FROM Transactions;


-- =========================================
-- 1. КЛИЕНТЫ С НЕПРЕРЫВНОЙ ИСТОРИЕЙ
-- =========================================
-- Покупки были во всех 12 месяцах

SELECT
    t.ID_client,

    COUNT(DISTINCT MONTH(t.date_new)) AS active_months,

    ROUND(AVG(t.Sum_payment),2) AS avg_check,

    ROUND(SUM(t.Sum_payment)/12,2) AS avg_month_sum,

    COUNT(*) AS total_operations

FROM Transactions t

WHERE t.date_new
BETWEEN '2015-06-01' AND '2016-05-31'

GROUP BY t.ID_client

HAVING active_months = 12;


-- =========================================
-- 2. СРЕДНИЙ ЧЕК ПО МЕСЯЦАМ
-- =========================================

SELECT
    YEAR(date_new) AS year_,
    MONTH(date_new) AS month_,

    ROUND(AVG(Sum_payment),2) AS avg_check_month

FROM Transactions

GROUP BY YEAR(date_new), MONTH(date_new)

ORDER BY year_, month_;


-- =========================================
-- 3. КОЛИЧЕСТВО ОПЕРАЦИЙ ПО МЕСЯЦАМ
-- =========================================

SELECT
    YEAR(date_new) AS year_,
    MONTH(date_new) AS month_,

    COUNT(*) AS operations_count

FROM Transactions

GROUP BY YEAR(date_new), MONTH(date_new)

ORDER BY year_, month_;


-- =========================================
-- 4. КОЛИЧЕСТВО АКТИВНЫХ КЛИЕНТОВ
-- =========================================

SELECT
    YEAR(date_new) AS year_,
    MONTH(date_new) AS month_,

    COUNT(DISTINCT ID_client) AS unique_clients

FROM Transactions

GROUP BY YEAR(date_new), MONTH(date_new)

ORDER BY year_, month_;


-- =========================================
-- 5. ДОЛЯ ОПЕРАЦИЙ ОТ ОБЩЕГО ЧИСЛА
-- =========================================

SELECT
    YEAR(date_new) AS year_,
    MONTH(date_new) AS month_,

    COUNT(*) AS operations_count,

    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM Transactions),
        2
    ) AS percent_operations

FROM Transactions

GROUP BY YEAR(date_new), MONTH(date_new)

ORDER BY year_, month_;


-- =========================================
-- 6. ДОЛЯ СУММЫ ОПЕРАЦИЙ
-- =========================================

SELECT
    YEAR(date_new) AS year_,
    MONTH(date_new) AS month_,

    ROUND(SUM(Sum_payment),2) AS total_sum,

    ROUND(
        SUM(Sum_payment) * 100.0 /
        (SELECT SUM(Sum_payment) FROM Transactions),
        2
    ) AS percent_sum

FROM Transactions

GROUP BY YEAR(date_new), MONTH(date_new)

ORDER BY year_, month_;


-- =========================================
-- 7. АНАЛИТИКА ПО ПОЛУ
-- =========================================
-- M / F / NA

SELECT
    YEAR(t.date_new) AS year_,
    MONTH(t.date_new) AS month_,

    COALESCE(c.Gender, 'NA') AS gender_group,

    COUNT(DISTINCT t.ID_client) AS clients_count,

    ROUND(SUM(t.Sum_payment),2) AS total_spent,

    ROUND(
        SUM(t.Sum_payment) * 100.0 /
        SUM(SUM(t.Sum_payment)) OVER (
            PARTITION BY YEAR(t.date_new),
            MONTH(t.date_new)
        ),
        2
    ) AS percent_spent

FROM Transactions t

LEFT JOIN Customers c
    ON t.ID_client = c.Id_client

GROUP BY
    YEAR(t.date_new),
    MONTH(t.date_new),
    gender_group

ORDER BY year_, month_, gender_group;


-- =========================================
-- 8. ВОЗРАСТНЫЕ ГРУППЫ
-- =========================================

SELECT

    CASE
        WHEN c.Age IS NULL THEN 'No Age'
        WHEN c.Age BETWEEN 0 AND 9 THEN '0-9'
        WHEN c.Age BETWEEN 10 AND 19 THEN '10-19'
        WHEN c.Age BETWEEN 20 AND 29 THEN '20-29'
        WHEN c.Age BETWEEN 30 AND 39 THEN '30-39'
        WHEN c.Age BETWEEN 40 AND 49 THEN '40-49'
        WHEN c.Age BETWEEN 50 AND 59 THEN '50-59'
        ELSE '60+'
    END AS age_group,

    COUNT(*) AS operations_count,

    ROUND(SUM(t.Sum_payment),2) AS total_sum,

    ROUND(AVG(t.Sum_payment),2) AS avg_check

FROM Transactions t

LEFT JOIN Customers c
    ON t.ID_client = c.Id_client

GROUP BY age_group

ORDER BY age_group;


-- =========================================
-- 9. ПОКВАРТАЛЬНАЯ АНАЛИТИКА ПО ВОЗРАСТУ
-- =========================================

SELECT

    YEAR(t.date_new) AS year_,

    QUARTER(t.date_new) AS quarter_num,

    CONCAT(
        YEAR(t.date_new),
        '-Q',
        QUARTER(t.date_new)
    ) AS quarter_,

    CASE
        WHEN c.Age IS NULL THEN 'No Age'
        WHEN c.Age BETWEEN 0 AND 9 THEN '0-9'
        WHEN c.Age BETWEEN 10 AND 19 THEN '10-19'
        WHEN c.Age BETWEEN 20 AND 29 THEN '20-29'
        WHEN c.Age BETWEEN 30 AND 39 THEN '30-39'
        WHEN c.Age BETWEEN 40 AND 49 THEN '40-49'
        WHEN c.Age BETWEEN 50 AND 59 THEN '50-59'
        ELSE '60+'
    END AS age_group,

    COUNT(*) AS operations_count,

    ROUND(SUM(t.Sum_payment),2) AS total_sum,

    ROUND(AVG(t.Sum_payment),2) AS avg_check,

    ROUND(
        SUM(t.Sum_payment) * 100.0 /
        SUM(SUM(t.Sum_payment)) OVER (
            PARTITION BY
                YEAR(t.date_new),
                QUARTER(t.date_new)
        ),
        2
    ) AS percent_of_quarter

FROM Transactions t

LEFT JOIN Customers c
    ON t.ID_client = c.Id_client

GROUP BY

    YEAR(t.date_new),

    QUARTER(t.date_new),

    CONCAT(
        YEAR(t.date_new),
        '-Q',
        QUARTER(t.date_new)
    ),

    age_group

ORDER BY
    year_,
    quarter_num,
    age_group;