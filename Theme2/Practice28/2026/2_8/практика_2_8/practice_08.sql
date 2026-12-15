SET search_path = oiaz, public;
-- 1. Перегляд усього довідника підрозділів (таблиця мала, LIMIT не обов'язковий)
SELECT * FROM unit;
Вибірка конкретних стовпців із зрозумілими заголовками (псевдонімами AS)
SELECT 
    report_id   AS "Номер донесення",
    report_date AS "Дата",
    direction   AS "Напрямок",
    report_type AS "Тип",
    severity    AS "Критичність"
FROM report
LIMIT 15;

-- Термінові розвідувальні донесення (SPOTREP) високої критичності (4 або 5)
-- на Східному ('E') та Південному ('S') напрямках

SELECT 
    report_id,
    report_dt,
    unit_id,
    direction,
    severity,
    summary
FROM report
WHERE report_type = 'SPOTREP'
  AND severity >= 4
  AND direction IN ('E', 'S')
LIMIT 20;

-- . Донесення за останні 7 діб із критичністю від 3 до 5
SELECT report_id,
       report_dt,
       unit_id,
       direction,
       severity,
       summary
FROM report
WHERE report_dt >= now() - interval '7 days'
  AND severity BETWEEN 3 AND 5
  order by report_dt DESC
LIMIT 20;


-- 2. Пошук донесень, у тексті яких згадується номер '#105'
select report_id, report_dt, summary
from report
where summary ILIKE '%#105%'
limit 10;

-- Перелік усіх унікальних типів показників у базі
select DISTINCT metric 
from report_item;

SELECT 
    report_dt,
    unit_id,
    direction,
    severity,
    summary
FROM report
WHERE report_type = 'SITREP'
ORDER BY severity DESC, report_dt DESC
LIMIT 10;


-- 2/1Донесення із зазначенням коду та назви підрозділу замість числового ID
SELECT 
r.report_id,
r.report_dt,    
u.unit_code,
u.unit_name,
r.direction,
r.severity
FROM report r
inner join unit u on r.unit_id = u.unit_id
WHERE r.severity >= 5
order by r.report_dt DESC
LIMIT 10;




-- 2/2 Кількість донесень та середня критичність по кожному підрозділу за останні 30 діб
SELECT 
    u.unit_code,
    u.unit_name,
    COUNT(r.report_id) AS total_reports,
    round(AVG(r.severity), 2) AS avg_severity,
    MAX(r.report_dt)              AS last_report_time
FROM unit u
LEFT JOIN report r 
    ON u.unit_id = r.unit_id 
   AND r.report_dt >= now() - INTERVAL '30 days'
GROUP BY u.unit_code, u.unit_name
HAVING COUNT(r.report_id) > 100
ORDER BY total_reports DESC;


-- 2/3 Сумарні втрати противника по напрямках та підрозділах за поточний місяць
SELECT 
    r.direction        AS "Напрямок",
    u.unit_name        AS "Підрозділ",
    ri.metric          AS "Показник",
    SUM(ri.value)      AS "Сумарне значення",
    MAX(ri.value)      AS "Максимум за одне донесення"
FROM report r
JOIN unit u ON r.unit_id = u.unit_id
JOIN report_item ri ON r.report_id = ri.report_id
WHERE ri.metric IN ('enemy_kia', 'enemy_eq')
  AND r.report_date >= date_trunc('month', CURRENT_DATE)
GROUP BY r.direction, u.unit_name, ri.metric
ORDER BY r.direction, u.unit_name, ri.metric;


-- 2/4Зведена аналітична довідка по підрозділах за останні 14 діб
-- Зведена аналітична довідка по підрозділах за останні 14 діб
WITH recent_metrics AS (
    SELECT 
        r.unit_id,
        ri.metric,
        ri.value
    FROM report r
    JOIN report_item ri ON r.report_id = ri.report_id
    WHERE r.report_dt >= now() - INTERVAL '14 days'
)
SELECT 
    u.unit_code AS "Код",
    u.unit_name AS "Підрозділ",
    COALESCE(SUM(rm.value) FILTER (WHERE rm.metric = 'engagements'), 0)    AS "Бойові зіткнення",
    COALESCE(SUM(rm.value) FILTER (WHERE rm.metric = 'enemy_kia'), 0)      AS "Втрати о/с пр-ка",
    COALESCE(SUM(rm.value) FILTER (WHERE rm.metric = 'enemy_eq'), 0)       AS "Знищено техніки",
    COALESCE(SUM(rm.value) FILTER (WHERE rm.metric = 'drone_mentions'), 0) AS "Застосування БпЛА",
    COALESCE(SUM(rm.value) FILTER (WHERE rm.metric = 'ew_mentions'), 0)    AS "Активність РЕБ"
FROM unit u
LEFT JOIN recent_metrics rm ON u.unit_id = rm.unit_id
GROUP BY u.unit_code, u.unit_name
ORDER BY "Бойові зіткнення" DESC;
