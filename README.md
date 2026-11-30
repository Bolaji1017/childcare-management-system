# Childcare Management System

A PHP and MySQL web application that manages child enrollment, attendance, billing and staff
homeroom assignments for a childcare center.

## Features
- **Roles:** admin, staff and parents, each with their own pages
- **Enrollment:** admin enrolls children into homerooms (limit of 15 per room, 2 parents per child)
- **Attendance:** parents sign children in and out, staff mark Present or Absent
- **Billing:** admin creates invoices, parents pay in full or in part (transaction-safe)
- **Staff schedule:** staff see their homeroom, admin assigns staff to rooms
- **Security:** prepared statements, input validation, password hashing, sessions,
  role checks, CSRF tokens and escaped output

## Requirements
- XAMPP (Apache + PHP 8.x)
- MySQL 8.0.16 or newer (needed for CHECK constraints)

## Setup
1. Clone this repository into your web root, for example `C:\xampp\htdocs\childcare-app`.
2. In MySQL Workbench, run `childcare_center/schema.sql` to create the database, tables and triggers.
3. Run Part 1 of `sql/test_data.sql` to load the sample data.
4. Copy `includes/config.example.php` to `includes/config.php` and enter your MySQL
   username and password.
5. Start Apache in the XAMPP Control Panel.
6. Open `http://localhost:8080/childcare-app/` (or without `:8080` if Apache uses port 80).

## Test accounts
| Role | Email | Password |
|------|-------|----------|
| Admin | carter@example.com | (the demo password you set) |
| Staff | lopez@example.com | (the demo password you set) |
| Parent | denise.johnson@example.com | (the demo password you set) |

Passwords are stored as hashes. Create demo hashes with PHP's `password_hash()` and save them in
the `password_hash` column of `staff` and `parent`.

## How to test
- `sql/test_data.sql`, Part 2: statements that should each **fail**, proving the constraints
  and triggers work. Run them one at a time.
- `sql/test_data.sql`, Part 3: join queries that check the relationships.
- In the app: log in as each role and follow the User Guide in the project report.

## Folder structure
```
includes/   database connection (db.php), login helpers (auth.php)
pages/      home, enroll, attendance, invoices, schedule
css/        stylesheet
sql/        schema.sql and test_data.sql
index.php   login page
logout.php  logout
```

## Author
Bolaji Parchment, solo project.