CREATE DATABASE FINAL_PROJECT1;
UPDATE customers SET Gender = NULL WHERE Gender = '';
UPDATE customers SET Age = NULL WHERE Age = '';
ALTER TABLE customers MODIFY Age INT NULL;

CREATE TABLE transactions
(date_new DATE,
Id_check INT,
ID_client INT,
Count_products DECIMAL (10, 3),
Sum_payment DECIMAL (10, 2));

LOAD DATA INFILE 'C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\TRANSACTIONS_final.csv'
INTO TABLE transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;


# 1. список клиентов с непрерывной историей за год, то есть каждый месяц на регулярной основе без пропусков за указанный годовой период, 
# средний чек за период с 01.06.2015 по 01.06.2016, средняя сумма покупок за месяц, количество всех операций по клиенту за период;

WITH monthly AS (
    SELECT 
        ID_client,
        DATE_FORMAT(date_new, '%Y-%m') AS ym,
        SUM(Sum_payment) AS monthly_sum,
        COUNT(Id_check) AS monthly_checks
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY ID_client, ym
)

SELECT 
    ID_client,
    SUM(monthly_sum) / SUM(monthly_checks) AS avg_sum_check,
    AVG(monthly_sum) AS avg_payment_month,
    SUM(monthly_checks) AS count_check
FROM monthly
GROUP BY ID_client
HAVING COUNT(ym) = 12;

# 2. информацию в разрезе месяцев:
# a) средняя сумма чека в месяц;
# b) среднее количество операций в месяц;
# c) среднее количество клиентов, которые совершали операции;
# d) долю от общего количества операций за год и долю в месяц от общей суммы операций;
# e) вывести % соотношение M/F/NA в каждом месяце с их долей затрат;

WITH monthly AS (
	SELECT 
		MONTH(t.date_new) AS month_number,
		DATE_FORMAT(t.date_new, '%M') AS month_name,
		SUM(t.Sum_payment) AS sum_check,
		COUNT(t.Id_check) AS count_id_check,
		COUNT(DISTINCT t.ID_client) AS count_client,
		SUM(CASE WHEN c.Gender = 'M' THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS opr_gender_M,
		SUM(CASE WHEN c.Gender = 'F' THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS opr_gender_F,
		SUM(CASE WHEN c.Gender IS NULL THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS opr_gender_NULL,

		SUM(CASE WHEN c.Gender = 'M' THEN t.Sum_payment ELSE 0 END) AS sum_M,
		SUM(CASE WHEN c.Gender = 'F' THEN t.Sum_payment ELSE 0 END) AS sum_F,
		SUM(CASE WHEN c.Gender IS NULL THEN t.Sum_payment ELSE 0 END) AS sum_NULL
	FROM transactions AS t
	JOIN customers AS c 
	ON t.Id_client = c.Id_client
	WHERE t.date_new >= '2015-06-01'
	AND t.date_new < '2016-06-01'
	GROUP BY month_number, month_name
)
SELECT 
	month_number,
	month_name,
# a) средняя сумма чека в месяц;
	sum_check / count_id_check AS avg_sum_check,
# b) среднее количество операций в месяц;
	count_id_check,
# c) среднее количество клиентов, которые совершали операции;
	count_client,
# d) долю от общего количества операций за год и долю в месяц от общей суммы операций;
	count_id_check * 100 / SUM(count_id_check) OVER () AS share_year,
	sum_check * 100 / SUM(sum_check) OVER () AS share_year_sum,
# e) вывести % соотношение M/F/NA в каждом месяце с их долей затрат;
	opr_gender_M,
	opr_gender_F,
	opr_gender_NULL,
	sum_M * 100 / sum_check AS share_sum_M,
	sum_F * 100 / sum_check AS share_sum_F,
	sum_NULL * 100 / sum_check AS share_sum_NULL
FROM monthly
ORDER BY month_number;

# 3. возрастные группы клиентов с шагом 10 лет и отдельно клиентов, у которых нет данной информации, 
# с параметрами сумма и количество операций за весь период, и поквартально - средние показатели и %.

WITH age_grouped AS (
	SELECT 
# возрастные группы клиентов с шагом 10 лет и отдельно клиентов, у которых нет данной информации
		CASE
        WHEN c.Age IS NULL THEN 'No Age'
        WHEN c.Age  < 10 THEN '0-9'
        WHEN c.Age  < 20 THEN '10-19'
        WHEN c.Age  < 30 THEN '20-29'
        WHEN c.Age  < 40 THEN '30-39'
        WHEN c.Age  < 50 THEN '40-49'
        WHEN c.Age  < 60 THEN '50-59'
        WHEN c.Age  < 70 THEN '60-69'
        WHEN c.Age  < 80 THEN '70-79'
        ELSE '80+'
    END AS age_group,
# параметр сумма, количество клиентов и операций за весь период
        COUNT(DISTINCT t.Id_client) AS count_clients,
		SUM(t.Sum_payment) AS sum_payment,
		COUNT(t.Id_check) AS count_id_check,
# поквартально - количество операций, суммы платежей и средние показатели
		SUM(CASE WHEN QUARTER(t.date_new) = 1 THEN 1 ELSE 0 END) AS Q1_sum_id_check,
        SUM(CASE WHEN QUARTER(t.date_new) = 1 THEN Sum_payment END) AS Q1_sum_payment,
		AVG(CASE WHEN QUARTER(t.date_new) = 1 THEN Sum_payment END) AS Q1_avg_payment,
		SUM(CASE WHEN QUARTER(t.date_new) = 2 THEN 1 ELSE 0 END) AS Q2_sum_id_check,
        SUM(CASE WHEN QUARTER(t.date_new) = 2 THEN Sum_payment END) AS Q2_sum_payment,
		AVG(CASE WHEN QUARTER(t.date_new) = 2 THEN Sum_payment END) AS Q2_avg_payment,
		SUM(CASE WHEN QUARTER(t.date_new) = 3 THEN 1 ELSE 0 END) AS Q3_sum_id_check,
        SUM(CASE WHEN QUARTER(t.date_new) = 3 THEN Sum_payment END) AS Q3_sum_payment,
		AVG(CASE WHEN QUARTER(t.date_new) = 3 THEN Sum_payment END) AS Q3_avg_payment,
		SUM(CASE WHEN QUARTER(t.date_new) = 4 THEN 1 ELSE 0 END) AS Q4_sum_id_check,
        SUM(CASE WHEN QUARTER(t.date_new) = 4 THEN Sum_payment END) AS Q4_sum_payment,
		AVG(CASE WHEN QUARTER(t.date_new) = 4 THEN Sum_payment END) AS Q4_avg_payment
	FROM customers AS c
		JOIN  transactions AS t
		ON c.Id_client = t.Id_client
	WHERE t.date_new >= '2015-06-01'
	AND t.date_new < '2016-06-01'
	GROUP BY age_group
	ORDER BY age_group)
SELECT age_group,
	   count_clients,
       sum_payment,
       count_id_check,
       Q1_sum_id_check,
       Q1_avg_payment,
# проценты за 1 квартал
       Q1_sum_id_check * 100 / count_id_check AS Q1_id_check_shape,
       Q1_sum_payment * 100 / sum_payment AS Q1_payment_shape,
       Q2_sum_id_check,
       Q2_avg_payment,
# проценты за 2 квартал
       Q2_sum_id_check * 100 / count_id_check AS Q2_id_check_shape,
       Q2_sum_payment * 100 / sum_payment AS Q2_payment_shape,
       Q3_sum_id_check,
       Q3_avg_payment,
# проценты за 3 квартал
       Q3_sum_id_check * 100 / count_id_check AS Q3_id_check_shape,
       Q3_sum_payment * 100 / sum_payment AS Q3_payment_shape,
       Q4_sum_id_check,
       Q4_avg_payment,
# проценты за 4 квартал
       Q4_sum_id_check * 100 / count_id_check AS Q4_id_check_shape,
       Q4_sum_payment * 100 / sum_payment AS Q4_payment_shape
FROM age_grouped;

