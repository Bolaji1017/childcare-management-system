-- Childcare Management System: sample data, constraint tests and join checks
-- Run childcare_center.sql first. Column names match the database used by the PHP app.
-- Demo password for every sample user: Test1234!

USE childcare_center;

-- =====================================================
-- PART 1: SAMPLE DATA (run once, on empty tables; every statement should succeed)
-- Run each INSERT as its own statement or run the whole part once. Running it twice
-- fails with Error 1062 (duplicate entry) because the ids are fixed.
-- =====================================================

-- Homeroom 101 has capacity 2 on purpose, so the capacity trigger is easy to test
INSERT INTO homeroom (homeroom_id, capacity) VALUES (101, 2), (102, 15);

INSERT INTO child (child_id, name, age) VALUES
    (1, 'Maya Johnson', 4),
    (2, 'Liam Johnson', 3),
    (3, 'Sofia Rivera', 5),
    (4, 'Noah Williams', 4),
    (5, 'Ava Brown', 2);

-- password_hash below is a bcrypt hash of the demo password Test1234!
INSERT INTO parent (parent_id, name, email, phone_number, password_hash) VALUES
    (1, 'Denise Johnson', 'denise.johnson@example.com', '7185550101', '$2y$10$xCwSoFl6pkMUKYryQ2aL3eOQOW09l4Nb19mMQS4.oe5ywrMIi2Hui'),
    (2, 'Marcus Johnson', 'marcus.johnson@example.com', '7185550102', '$2y$10$xCwSoFl6pkMUKYryQ2aL3eOQOW09l4Nb19mMQS4.oe5ywrMIi2Hui'),
    (3, 'Elena Rivera',   'elena.rivera@example.com',   '7185550103', '$2y$10$xCwSoFl6pkMUKYryQ2aL3eOQOW09l4Nb19mMQS4.oe5ywrMIi2Hui'),
    (4, 'Tasha Brown',    'tasha.brown@example.com',    '7185550104', '$2y$10$xCwSoFl6pkMUKYryQ2aL3eOQOW09l4Nb19mMQS4.oe5ywrMIi2Hui');

-- Staff 1 is the admin, staff 2 is regular staff
INSERT INTO staff (staff_id, name, email, homeroom_id, phone_number, password_hash, role) VALUES
    (1, 'Ms. Carter', 'carter@example.com', 101, '7185550201', '$2y$10$xCwSoFl6pkMUKYryQ2aL3eOQOW09l4Nb19mMQS4.oe5ywrMIi2Hui', 'admin'),
    (2, 'Mr. Lopez',  'lopez@example.com',  102, '7185550202', '$2y$10$xCwSoFl6pkMUKYryQ2aL3eOQOW09l4Nb19mMQS4.oe5ywrMIi2Hui', 'staff');

-- Maya has 2 parents, Liam has 1 (Denise has 2 children: a many-to-many case)
INSERT INTO parent_child (parent_id, child_id) VALUES
    (1, 1), (2, 1),
    (1, 2),
    (3, 3),
    (3, 4),
    (4, 5);

-- Homeroom 101 gets 2 children (now full), homeroom 102 gets 1
INSERT INTO enrollment (enrollment_id, child_id, homeroom_id) VALUES
    (1, 1, 101),
    (2, 2, 101),
    (3, 3, 102);

INSERT INTO attendance (attendance_id, `date`, child_id, record, time_in, time_out) VALUES
    (1, '2026-11-16', 1, 'Present', '08:05:00', '16:30:00'),
    (2, '2026-11-16', 2, 'Present', '08:10:00', NULL),     -- signed in, not out yet
    (3, '2026-11-16', 3, 'Absent',  NULL,       NULL),
    (4, '2026-11-17', 1, 'Present', '08:00:00', '17:00:00');

INSERT INTO invoices (invoice_id, parent_id, due_date, amount_requested) VALUES
    (1, 1, '2026-12-01', 450.00),
    (2, 3, '2026-12-01', 300.00);

INSERT INTO payments (payment_id, invoice_id, parent_id, amount_paid) VALUES
    (1, 1, 1, 200.00),   -- partial payment
    (2, 1, 1, 250.00);   -- invoice 1 now fully paid

-- Quick check: every table should now have rows
SELECT 'homeroom' AS tbl, COUNT(*) AS row_count FROM homeroom
UNION ALL SELECT 'child', COUNT(*) FROM child
UNION ALL SELECT 'parent', COUNT(*) FROM parent
UNION ALL SELECT 'staff', COUNT(*) FROM staff
UNION ALL SELECT 'parent_child', COUNT(*) FROM parent_child
UNION ALL SELECT 'enrollment', COUNT(*) FROM enrollment
UNION ALL SELECT 'attendance', COUNT(*) FROM attendance
UNION ALL SELECT 'invoices', COUNT(*) FROM invoices
UNION ALL SELECT 'payments', COUNT(*) FROM payments;


-- =====================================================
-- PART 2: CONSTRAINT TESTS (run ONE statement at a time; every one should FAIL)
-- Expected error is in the comment above each statement.
-- Highlight a single statement and run only that selection.
-- =====================================================

-- 1. Capacity trigger: homeroom 101 (capacity 2) is full
--    Expect: Error 1644 "Homeroom is at capacity"
INSERT INTO enrollment (child_id, homeroom_id) VALUES (4, 101);

-- 2. Two-parent trigger: Maya (child 1) already has 2 parents
--    Expect: Error 1644 "A child can have at most 2 parents"
INSERT INTO parent_child (parent_id, child_id) VALUES (3, 1);

-- 3. A child can only be enrolled once (UNIQUE on enrollment.child_id)
--    Expect: Error 1062 Duplicate entry
INSERT INTO enrollment (child_id, homeroom_id) VALUES (1, 102);

-- 4. One attendance record per child per day (UNIQUE child_id, date)
--    Expect: Error 1062 Duplicate entry
INSERT INTO attendance (`date`, child_id, record) VALUES ('2026-11-16', 1, 'Absent');

-- 5. Sign-out before sign-in (CHECK time_out >= time_in)
--    Expect: Error 3819 Check constraint violated
INSERT INTO attendance (`date`, child_id, record, time_in, time_out)
VALUES ('2026-11-18', 1, 'Present', '17:00:00', '08:00:00');

-- 6. Invalid record value (ENUM only allows Present or Absent)
--    Expect: Error 1265 Data truncated for column 'record'
INSERT INTO attendance (`date`, child_id, record) VALUES ('2026-11-18', 2, 'Late');

-- 7. Negative age (CHECK age >= 0)
--    Expect: Error 3819 Check constraint violated
INSERT INTO child (name, age) VALUES ('Test Child', -1);

-- 8. Duplicate parent email (UNIQUE)
--    Expect: Error 1062 Duplicate entry
INSERT INTO parent (name, email, phone_number)
VALUES ('Copy Cat', 'denise.johnson@example.com', '7185550999');

-- 9. Staff assigned to a homeroom that doesn't exist (FK)
--    Expect: Error 1452 Cannot add or update a child row
INSERT INTO staff (name, email, homeroom_id, phone_number)
VALUES ('Test Staff', 'test@example.com', 999, '7185550998');

-- 10. Homeroom capacity of 0 (CHECK capacity > 0)
--     Expect: Error 3819 Check constraint violated
INSERT INTO homeroom (homeroom_id, capacity) VALUES (103, 0);

-- 11. Invoice amount of 0 (CHECK amount_requested > 0)
--     Expect: Error 3819 Check constraint violated
INSERT INTO invoices (parent_id, due_date, amount_requested) VALUES (1, '2026-12-01', 0);

-- 12. Payment against an invoice that doesn't exist (FK)
--     Expect: Error 1452 Cannot add or update a child row
INSERT INTO payments (invoice_id, parent_id, amount_paid) VALUES (999, 1, 50.00);

-- 13. Deleting a homeroom that still has children enrolled (FK, no cascade)
--     Expect: Error 1451 Cannot delete or update a parent row
DELETE FROM homeroom WHERE homeroom_id = 101;


-- =====================================================
-- PART 3: SIMPLE JOINS TO VERIFY THE RELATIONSHIPS
-- =====================================================

-- Homeroom roster: which children are in which room
SELECT h.homeroom_id, c.name AS child
FROM homeroom h
JOIN enrollment e ON e.homeroom_id = h.homeroom_id
JOIN child c ON c.child_id = e.child_id
ORDER BY h.homeroom_id, c.name;

-- Children with their parents
SELECT c.name AS child, p.name AS parent
FROM child c
JOIN parent_child pc ON pc.child_id = c.child_id
JOIN parent p ON p.parent_id = pc.parent_id
ORDER BY c.name;

-- Capacity check: how full is each homeroom
SELECT h.homeroom_id, h.capacity, COUNT(e.enrollment_id) AS enrolled
FROM homeroom h
LEFT JOIN enrollment e ON e.homeroom_id = h.homeroom_id
GROUP BY h.homeroom_id, h.capacity;

-- Invoice balances per parent
SELECT p.name, i.invoice_id, i.amount_requested,
       COALESCE(SUM(pay.amount_paid), 0) AS paid,
       i.amount_requested - COALESCE(SUM(pay.amount_paid), 0) AS balance
FROM invoices i
JOIN parent p ON p.parent_id = i.parent_id
LEFT JOIN payments pay ON pay.invoice_id = i.invoice_id
GROUP BY p.name, i.invoice_id, i.amount_requested;

-- Staff with their homeroom
SELECT s.name AS staff, s.role, s.homeroom_id
FROM staff s
JOIN homeroom h ON h.homeroom_id = s.homeroom_id
ORDER BY s.homeroom_id, s.name;
