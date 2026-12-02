-- FRANKENSTEIN DB practice. Run in a dedicated practice database in pgAdmin.
-- Creates a new schema; does not drop any objects.
CREATE SCHEMA IF NOT EXISTS franken_practice;
SET search_path TO franken_practice, public;
CREATE TABLE IF NOT EXISTS airline(airline_id INT PRIMARY KEY, airline_name TEXT NOT NULL, airline_code TEXT NOT NULL UNIQUE, airline_country TEXT);
CREATE TABLE IF NOT EXISTS airport(airport_id INT PRIMARY KEY, airport_name TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS passengers(passenger_id INT PRIMARY KEY, first_name TEXT NOT NULL, last_name TEXT NOT NULL, gender TEXT, date_of_birth DATE);
CREATE TABLE IF NOT EXISTS flights(flight_id INT PRIMARY KEY, airline_id INT REFERENCES airline, departure_airport_id INT REFERENCES airport, arrival_airport_id INT REFERENCES airport, flight_no TEXT, scheduled_departure DATE, scheduled_arrival DATE, status TEXT);
CREATE TABLE IF NOT EXISTS booking(booking_id INT PRIMARY KEY, passenger_id INT REFERENCES passengers, status TEXT DEFAULT 'Active' CHECK(status IN ('Active','Cancelled')), created_at TIMESTAMP DEFAULT now());
CREATE TABLE IF NOT EXISTS booking_flight(booking_id INT REFERENCES booking, flight_id INT REFERENCES flights, PRIMARY KEY(booking_id,flight_id));
CREATE TABLE IF NOT EXISTS baggage(baggage_id INT PRIMARY KEY, booking_id INT REFERENCES booking, weight NUMERIC CHECK(weight>=0));
CREATE TABLE IF NOT EXISTS baggage_check(baggage_check_id INT PRIMARY KEY, passenger_id INT REFERENCES passengers, check_result TEXT);
CREATE TABLE IF NOT EXISTS boarding_pass(boarding_pass_id INT PRIMARY KEY, booking_id INT REFERENCES booking, seat TEXT);
CREATE TABLE IF NOT EXISTS accounts(id INT PRIMARY KEY, balance NUMERIC CHECK(balance>=0));
CREATE TABLE IF NOT EXISTS employees(id INT PRIMARY KEY, first_name TEXT NOT NULL, last_name TEXT NOT NULL, performance_rating INT CHECK(performance_rating BETWEEN 1 AND 5), salary NUMERIC);
CREATE TABLE IF NOT EXISTS employee_audits(employee_id INT, last_name TEXT, changed_on TIMESTAMP);
CREATE TABLE IF NOT EXISTS articles(id INT PRIMARY KEY, tags TEXT[]);
CREATE TABLE IF NOT EXISTS logs(id INT PRIMARY KEY, created_at TIMESTAMP);
INSERT INTO airline VALUES (1,'Air Astana','KC','Kazakhstan'),(2,'FlyArystan','FS','Kazakhstan') ON CONFLICT DO NOTHING;
INSERT INTO airport VALUES (1,'Almaty'),(2,'Astana'),(3,'Taraz') ON CONFLICT DO NOTHING;
INSERT INTO passengers VALUES (1,'Aida','Ali','Female','2006-01-03'),(2,'Dani','Kim','Male','2005-07-10'),(3,'Mira','Lee','Female',NULL),(4,'Ali','Ali','Male','2006-09-01') ON CONFLICT DO NOTHING;
INSERT INTO flights VALUES (1,1,1,2,'KC101','2026-12-09','2026-12-09','Boarding'),(2,2,2,3,'FS201','2026-12-10','2026-12-10','available'),(3,1,3,1,'KC301','2026-12-11','2026-12-11','available') ON CONFLICT DO NOTHING;
INSERT INTO booking(booking_id,passenger_id,status) VALUES (101,1,'Active'),(102,1,'Cancelled'),(103,2,'Active'),(104,4,'Cancelled') ON CONFLICT DO NOTHING;
INSERT INTO booking_flight VALUES(101,1),(101,2),(102,2),(103,3),(104,1) ON CONFLICT DO NOTHING;
INSERT INTO baggage VALUES(1,101,15),(2,103,20) ON CONFLICT DO NOTHING;
INSERT INTO baggage_check VALUES(1,1,'Not checked'),(2,2,'Checked') ON CONFLICT DO NOTHING;
INSERT INTO boarding_pass VALUES(1,101,'12A'),(2,103,'15B') ON CONFLICT DO NOTHING;
INSERT INTO accounts VALUES(1,1000),(2,500) ON CONFLICT DO NOTHING;
INSERT INTO employees VALUES(1,'John','Doe',4,55000),(2,'Lily','Bush',5,75000),(3,'Sophia','Martinez',2,40000) ON CONFLICT DO NOTHING;
INSERT INTO articles VALUES(1,ARRAY['sql','db']),(2,ARRAY['ads']) ON CONFLICT DO NOTHING;
INSERT INTO logs VALUES(1,'2026-12-01'),(2,'2026-12-02') ON CONFLICT DO NOTHING;
-- In another query tab, run SET search_path TO franken_practice, public; first.
