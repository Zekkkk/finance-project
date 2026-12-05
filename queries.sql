
-- Exercise 1: Flag vs. actual fraud

ELECT is_fraud, is_flagged_fraud, COUNT(*) AS transactions
FROM transactions
GROUP BY is_fraud, is_flagged_fraud
ORDER BY is_fraud, is_flagged_fraud;


-- Exercise 2: Average transaction size by type

SELECT type, ROUND(AVG(amount)::numeric, 2) AS avg_amount
FROM transactions
GROUP BY type
ORDER BY avg_amount DESC;


-- Exercise 3: Fraud transactions that empty the account

SELECT COUNT(*) AS total_fraud,
       COUNT(*) FILTER (WHERE newbalance_orig = 0) AS emptied_accounts
FROM transactions
WHERE is_fraud = 1; s