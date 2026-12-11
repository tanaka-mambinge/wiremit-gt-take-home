-- fake data for local testing

INSERT INTO customers (full_name, phone) VALUES
    ('Tendai Moyo',     '+263770000001'),  -- id 1
    ('Nyasha Dube',     '+263770000002'),  -- id 2
    ('Kudzai Ncube',    '+263770000003'),  -- id 3
    ('Ruvimbo Sibanda', '+263770000004');  -- id 4, no transfers

INSERT INTO recipients (customer_id, full_name, phone, pinned) VALUES
    (1, 'Rudo Moyo',     '+263780000001', TRUE),   -- id 1
    (1, 'Farai Chuma',   '+263780000002', TRUE),   -- id 2
    (1, 'Chipo Banda',   '+27820000003',  FALSE),  -- id 3
    (2, 'Tapiwa Dube',   '+263780000004', TRUE),   -- id 4
    (2, 'Memory Phiri',  '+27820000005',  FALSE),  -- id 5
    (3, 'Blessing Ncube','+263780000006', FALSE),  -- id 6
    (2, 'Sekai Dube',    '+263780000007', TRUE),   -- id 7
    (2, 'Brian Moyo',    '+27820000008',  FALSE),  -- id 8
    (3, 'Tariro Ncube',  '+263780000009', TRUE),   -- id 9
    (3, 'Joseph Mpofu',  '+263780000010', TRUE),   -- id 10
    (3, 'Gloria Zulu',   '+27820000011',  FALSE),  -- id 11
    (4, 'Simba Sibanda', '+263780000012', TRUE),   -- id 12
    (4, 'Anesu Sibanda', '+263780000013', TRUE),   -- id 13
    (4, 'Kelvin Ndlovu', '+27820000014',  FALSE),  -- id 14
    (4, 'Esther Sibanda','+263780000015', FALSE),  -- id 15
    (1, 'Peter Moyo',    '+263780000016', FALSE);  -- id 16

-- dates are relative to now so the queries always return something.
-- GREATEST stops "this month" rows slipping into last month early in a month.
WITH this_month AS (
    SELECT date_trunc('month', now(), 'Africa/Harare') AS first_day
)
INSERT INTO transfers (customer_id, recipient_id, amount, fee, total, status, created_at, status_changed_at)
SELECT customer_id, recipient_id, amount, fee, total, status, created_at,
       CASE WHEN status <> 'PENDING' THEN LEAST(now(), created_at + time_to_finish) END
FROM this_month AS m,
LATERAL (VALUES
    -- Last month
    (1, 1,  100.00,  3.00,  103.00, 'PAID',      m.first_day - INTERVAL '20 days', INTERVAL '10 minutes'),
    (1, 2,  250.00,  7.50,  257.50, 'CANCELLED', m.first_day - INTERVAL '9 days',  INTERVAL '5 minutes'),
    (2, 4,  400.00, 12.00,  412.00, 'PAID',      m.first_day - INTERVAL '3 days',  INTERVAL '15 minutes'),
    -- This month
    (1, 1, 1000.00, 30.00, 1030.00, 'PAID',
        GREATEST(now() - INTERVAL '9 days', m.first_day), INTERVAL '15 minutes'),
    (1, 2,   50.00,  2.00,   52.00, 'PAID',
        GREATEST(now() - INTERVAL '6 days', m.first_day), INTERVAL '10 minutes'),
    (1, 3,   80.00,  2.40,   82.40, 'FAILED',
        GREATEST(now() - INTERVAL '4 days', m.first_day), INTERVAL '3 minutes'),
    (2, 5,  150.00,  4.50,  154.50, 'PENDING',
        GREATEST(now() - INTERVAL '2 days', m.first_day), NULL),
    (3, 6,  500.00, 15.00,  515.00, 'PAID',
        GREATEST(now() - INTERVAL '1 day', m.first_day), INTERVAL '12 minutes'),
    (1, 1,   66.67,  2.00,   68.67, 'PENDING',   now() - INTERVAL '3 hours',    NULL),
    (1, 3,   10.00,  2.00,   12.00, 'CANCELLED', now() - INTERVAL '2 hours',    INTERVAL '2 minutes'),
    (2, 4,  120.00,  3.60,  123.60, 'PAID',      now() - INTERVAL '90 minutes', INTERVAL '8 minutes'),
    (1, 2,   25.00,  2.00,   27.00, 'PENDING',   now() - INTERVAL '10 minutes', NULL)
) AS sample (customer_id, recipient_id, amount, fee, total, status, created_at, time_to_finish);
