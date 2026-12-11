-- (a) pending for more than an hour
SELECT t.id,
       c.full_name AS customer,
       r.full_name AS recipient,
       t.amount,
       t.created_at
FROM transfers t
JOIN customers c ON c.id = t.customer_id
JOIN recipients r ON r.id = t.recipient_id
WHERE t.status = 'PENDING'
  AND t.created_at < now() - INTERVAL '1 hour'
ORDER BY t.created_at;

-- (b) this month's totals per customer (cancelled and failed don't count)
SELECT c.id,
       c.full_name   AS customer,
       SUM(t.amount) AS total_amount,
       SUM(t.fee)    AS total_fees
FROM transfers t
JOIN customers c ON c.id = t.customer_id
WHERE t.status IN ('PENDING', 'PAID')
  AND t.created_at >= date_trunc('month', now(), 'Africa/Harare')
  -- add the month in Harare time, adding it in UTC can end a month early
  AND t.created_at < (date_trunc('month', now() AT TIME ZONE 'Africa/Harare') + INTERVAL '1 month')
                     AT TIME ZONE 'Africa/Harare'
GROUP BY c.id, c.full_name
ORDER BY total_amount DESC, c.id;

-- (c) never sent anything
SELECT c.id,
       c.full_name AS customer
FROM customers c
WHERE NOT EXISTS (SELECT 1 FROM transfers t WHERE t.customer_id = c.id)
ORDER BY c.id;
