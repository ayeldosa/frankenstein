-- FRANKENSTEIN traps lab. Run db-practice.sql first, in the same dedicated test database.
-- Every block states the expected result, which was checked on PostgreSQL 16.
-- Statements marked "ERROR EXPECTED" are commented out: uncomment ONE, run it alone, then ROLLBACK if needed.
SET search_path TO franken_practice, public;

-- ===== 1. NULL traps =====
-- Expect 2: Mira (NULL date_of_birth) is dropped, because NULL <> date is UNKNOWN.
SELECT count(*) FROM passengers WHERE date_of_birth <> '2006-01-03';
-- Expect 0: NOT IN with a NULL in the list never gives TRUE.
SELECT count(*) FROM passengers WHERE gender NOT IN ('Female', NULL);
-- Expect 4 | 3: COUNT(*) counts rows, COUNT(column) skips NULL.
SELECT count(*) AS all_rows, count(date_of_birth) AS non_null_dob FROM passengers;
-- Expect INSERT succeeds: a CHECK that evaluates to UNKNOWN passes.
BEGIN; INSERT INTO accounts VALUES (3, NULL); SELECT * FROM accounts ORDER BY id; ROLLBACK;

-- ===== 2. JOIN traps =====
-- Expect 4 (INNER), 5 (LEFT), 4 (COUNT of right column), 5 (FULL).
SELECT count(*) AS inner_rows FROM passengers p JOIN booking b ON p.passenger_id=b.passenger_id;
SELECT count(*) AS left_rows  FROM passengers p LEFT JOIN booking b ON p.passenger_id=b.passenger_id;
SELECT count(b.booking_id) AS left_count_col FROM passengers p LEFT JOIN booking b ON p.passenger_id=b.passenger_id;
SELECT count(*) AS full_rows  FROM passengers p FULL JOIN booking b ON p.passenger_id=b.passenger_id;
-- Expect 4 rows (filter in ON keeps every passenger) versus 2 rows (filter in WHERE removes NULL rows).
SELECT p.first_name, b.booking_id FROM passengers p LEFT JOIN booking b ON p.passenger_id=b.passenger_id AND b.status='Active' ORDER BY 1;
SELECT p.first_name, b.booking_id FROM passengers p LEFT JOIN booking b ON p.passenger_id=b.passenger_id WHERE b.status='Active' ORDER BY 1;
-- Expect Mira has count 1 with COUNT(*) but 0 with COUNT(b.booking_id).
SELECT p.first_name, count(*) AS count_star, count(b.booking_id) AS count_col FROM passengers p LEFT JOIN booking b ON p.passenger_id=b.passenger_id GROUP BY p.first_name ORDER BY 1;
-- Expect Mira (anti-join).
SELECT p.first_name FROM passengers p LEFT JOIN booking b ON p.passenger_id=b.passenger_id WHERE b.booking_id IS NULL;
-- Expect 0: NATURAL JOIN uses the only shared column name (status).
SELECT count(*) FROM flights NATURAL JOIN booking;
-- Expect 3 rows and 2 distinct bookings for passenger 1 (fan-out).
SELECT count(*) AS rows_, count(DISTINCT b.booking_id) AS bookings FROM passengers p JOIN booking b ON p.passenger_id=b.passenger_id JOIN booking_flight bf ON bf.booking_id=b.booking_id WHERE p.passenger_id=1;
-- ERROR EXPECTED (aggregate without GROUP BY):   SELECT passenger_id, count(*) FROM booking;
-- ERROR EXPECTED (aggregate in WHERE):           SELECT passenger_id FROM booking WHERE count(*) > 1 GROUP BY passenger_id;
-- ERROR EXPECTED (alias not visible in WHERE):   SELECT booking_id AS id FROM booking WHERE id = 101;

-- ===== 3. Views =====
DROP VIEW IF EXISTS lab_active_booking; DROP MATERIALIZED VIEW IF EXISTS lab_mv;
CREATE VIEW lab_active_booking AS SELECT * FROM booking WHERE status='Active';
-- Without CHECK OPTION the insert succeeds, but the row is invisible through the view (expect 1 then 0).
BEGIN;
INSERT INTO lab_active_booking(booking_id,passenger_id,status) VALUES (105,3,'Cancelled');
SELECT (SELECT count(*) FROM booking WHERE booking_id=105) AS in_table, (SELECT count(*) FROM lab_active_booking WHERE booking_id=105) AS in_view;
ROLLBACK;
-- ERROR EXPECTED (violates check option): recreate with WITH CHECK OPTION and repeat the INSERT.
-- Materialized view keeps a snapshot until REFRESH (expect 4, then 5 after refresh).
CREATE MATERIALIZED VIEW lab_mv AS SELECT count(*) AS n FROM booking;
BEGIN;
INSERT INTO booking(booking_id,passenger_id,status) VALUES (200,3,'Active');
SELECT n FROM lab_mv;
REFRESH MATERIALIZED VIEW lab_mv;
SELECT n FROM lab_mv;
ROLLBACK;
-- ERROR EXPECTED (needs a unique index):  REFRESH MATERIALIZED VIEW CONCURRENTLY lab_mv;
-- ERROR EXPECTED (views cannot be indexed): CREATE INDEX ON lab_active_booking(booking_id);
DROP VIEW lab_active_booking; DROP MATERIALIZED VIEW lab_mv;

-- ===== 4. Transactions =====
-- DDL is transactional (expect NULL, so the table does not exist).
BEGIN; CREATE TABLE lab_tmp(x INT); ROLLBACK;
SELECT to_regclass('lab_tmp');
-- Sequences are not rolled back (expect 2).
DROP SEQUENCE IF EXISTS lab_seq; CREATE SEQUENCE lab_seq;
BEGIN; SELECT nextval('lab_seq'); ROLLBACK;
SELECT nextval('lab_seq');
DROP SEQUENCE lab_seq;
-- Savepoints (expect 800).
UPDATE accounts SET balance=1000 WHERE id=1;
BEGIN;
UPDATE accounts SET balance=balance-200 WHERE id=1;
SAVEPOINT a;
UPDATE accounts SET balance=balance-300 WHERE id=1;
SAVEPOINT b;
UPDATE accounts SET balance=balance+100 WHERE id=1;
ROLLBACK TO a;
COMMIT;
SELECT balance FROM accounts WHERE id=1;
-- ERROR EXPECTED (aborted transaction: COMMIT acts as ROLLBACK, balance stays 1000):
--   UPDATE accounts SET balance=1000 WHERE id=1; BEGIN; UPDATE accounts SET balance=balance-200 WHERE id=1; SELECT 1/0; COMMIT; SELECT balance FROM accounts WHERE id=1;

-- ===== 5. PL/pgSQL =====
-- Expect NOTICE 9, 321, 16.
DO $$ DECLARE total INT := 0; BEGIN FOR i IN 1..5 LOOP CONTINUE WHEN i % 2 = 0; total := total + i; END LOOP; RAISE NOTICE '%', total; END $$;
DO $$ DECLARE s INT := 0; BEGIN FOR i IN REVERSE 3..1 LOOP s := s * 10 + i; END LOOP; RAISE NOTICE '%', s; END $$;
DO $$ DECLARE n INT := 1; BEGIN WHILE n < 10 LOOP n := n * 2; END LOOP; RAISE NOTICE '%', n; END $$;
-- SELECT INTO without STRICT takes the first row (expect NOTICE Aida).
DO $$ DECLARE v TEXT; BEGIN SELECT first_name INTO v FROM passengers ORDER BY passenger_id; RAISE NOTICE '%', v; END $$;
-- A block with EXCEPTION rolls back its own changes (expect count 0).
DO $$ BEGIN INSERT INTO accounts VALUES (9, 10); PERFORM 1/0; EXCEPTION WHEN division_by_zero THEN RAISE NOTICE 'caught'; END $$;
SELECT count(*) FROM accounts WHERE id=9;
-- PL/pgSQL CASE statement without ELSE (ERROR EXPECTED: case not found):
--   DO $$ DECLARE x INT := 5; BEGIN CASE x WHEN 1 THEN RAISE NOTICE 'one'; END CASE; END $$;

-- ===== 6. Triggers (inside a transaction, rolled back at the end) =====
BEGIN;
CREATE TABLE lab_audit_row(x INT); CREATE TABLE lab_audit_stmt(x INT);
CREATE FUNCTION lab_fr() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN INSERT INTO lab_audit_row VALUES (1); RETURN NULL; END $$;
CREATE FUNCTION lab_fs() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN INSERT INTO lab_audit_stmt VALUES (1); RETURN NULL; END $$;
CREATE TRIGGER lab_tr AFTER UPDATE ON employees FOR EACH ROW EXECUTE FUNCTION lab_fr();
CREATE TRIGGER lab_ts AFTER UPDATE ON employees FOR EACH STATEMENT EXECUTE FUNCTION lab_fs();
UPDATE employees SET salary = salary + 1;
-- Expect 3 and 1.
SELECT (SELECT count(*) FROM lab_audit_row) AS row_trigger_calls, (SELECT count(*) FROM lab_audit_stmt) AS statement_trigger_calls;
-- BEFORE DELETE that returns NEW cancels the delete (expect count stays 1).
CREATE FUNCTION lab_bad() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RETURN NEW; END $$;
CREATE TRIGGER lab_bad_del BEFORE DELETE ON accounts FOR EACH ROW EXECUTE FUNCTION lab_bad();
DELETE FROM accounts WHERE id=1;
SELECT count(*) FROM accounts WHERE id=1;
ROLLBACK;
