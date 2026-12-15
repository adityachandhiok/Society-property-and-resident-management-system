-- ============================================================
-- DBMS PROJECT: Society Property & Resident Management System
-- Based on submitted Phases 1, 2, 3 and 4
-- MySQL 8.0+ | Run the complete file in MySQL Workbench
--
-- NOTE: This is a RESET script for this project database.
-- It drops/recreates SocietyManagement and its project objects.
-- Back up any existing data in this database before running.
-- ============================================================

CREATE DATABASE IF NOT EXISTS SocietyManagement;
USE SocietyManagement;

-- Remove stored programs first so the script can be rerun.
DROP TRIGGER IF EXISTS Update_Bill_Status_After_Payment_Insert;
DROP TRIGGER IF EXISTS Validate_Payment_Before_Insert;
DROP PROCEDURE IF EXISTS Record_Maintenance_Payment;
DROP PROCEDURE IF EXISTS Update_Complaint_Status;
DROP PROCEDURE IF EXISTS Generate_Bill_Balance_Report;
DROP PROCEDURE IF EXISTS Generate_Open_Complaints_Report;
DROP FUNCTION IF EXISTS Get_Maintenance_Bill_Balance;
DROP FUNCTION IF EXISTS Get_Amenity_Booking_Charge;

-- Drop tables in child-to-parent order to respect foreign keys.
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS Amenity_Booking;
DROP TABLE IF EXISTS Amenity;
DROP TABLE IF EXISTS Visitor_Visit;
DROP TABLE IF EXISTS Visitor;
DROP TABLE IF EXISTS Complaint;
DROP TABLE IF EXISTS Payment;
DROP TABLE IF EXISTS Maintenance_Bill;
DROP TABLE IF EXISTS Parking_Slot;
DROP TABLE IF EXISTS Property_Occupancy;
DROP TABLE IF EXISTS Resident;
DROP TABLE IF EXISTS Flat;
DROP TABLE IF EXISTS Tower;
DROP TABLE IF EXISTS Society;
SET FOREIGN_KEY_CHECKS = 1;

-- ============================================================
-- PHASE 2 + 3: RELATIONAL SCHEMA (13 NORMALIZED TABLES)
-- ============================================================

CREATE TABLE Society (
    Society_ID INT PRIMARY KEY AUTO_INCREMENT,
    Society_Name VARCHAR(100) NOT NULL,
    Address VARCHAR(255) NOT NULL,
    Registration_Date DATE,
    Contact_Number VARCHAR(20)
) ENGINE=InnoDB;

CREATE TABLE Tower (
    Tower_ID INT PRIMARY KEY AUTO_INCREMENT,
    Society_ID INT NOT NULL,
    Tower_Name VARCHAR(50) NOT NULL,
    Number_of_Floors SMALLINT NOT NULL CHECK (Number_of_Floors > 0),
    Total_Flats SMALLINT NOT NULL CHECK (Total_Flats >= 0),
    UNIQUE (Society_ID, Tower_Name),
    CONSTRAINT fk_tower_society
        FOREIGN KEY (Society_ID) REFERENCES Society(Society_ID)
) ENGINE=InnoDB;

CREATE TABLE Flat (
    Flat_ID INT PRIMARY KEY AUTO_INCREMENT,
    Tower_ID INT NOT NULL,
    Flat_Number VARCHAR(20) NOT NULL,
    Floor_Number SMALLINT NOT NULL CHECK (Floor_Number >= 0),
    Flat_Type VARCHAR(30) NOT NULL,
    Area DECIMAL(8,2) NOT NULL CHECK (Area > 0),
    Status VARCHAR(25) NOT NULL
        CHECK (Status IN ('Occupied','Vacant','Under Maintenance')),
    UNIQUE (Tower_ID, Flat_Number),
    CONSTRAINT fk_flat_tower
        FOREIGN KEY (Tower_ID) REFERENCES Tower(Tower_ID)
) ENGINE=InnoDB;

CREATE TABLE Resident (
    Resident_ID INT PRIMARY KEY AUTO_INCREMENT,
    First_Name VARCHAR(50) NOT NULL,
    Last_Name VARCHAR(50) NOT NULL,
    Phone VARCHAR(20) NOT NULL UNIQUE,
    Email VARCHAR(120) UNIQUE,
    Resident_Type VARCHAR(20) NOT NULL
        CHECK (Resident_Type IN ('Owner','Tenant'))
) ENGINE=InnoDB;

CREATE TABLE Property_Occupancy (
    Occupancy_ID INT PRIMARY KEY AUTO_INCREMENT,
    Resident_ID INT NOT NULL,
    Flat_ID INT NOT NULL,
    Occupancy_Type VARCHAR(20) NOT NULL
        CHECK (Occupancy_Type IN ('Owner','Tenant')),
    Start_Date DATE NOT NULL,
    End_Date DATE,
    Status VARCHAR(20) NOT NULL
        CHECK (Status IN ('Active','Ended','Pending')),
    CHECK (End_Date IS NULL OR End_Date >= Start_Date),
    CONSTRAINT fk_occupancy_resident
        FOREIGN KEY (Resident_ID) REFERENCES Resident(Resident_ID),
    CONSTRAINT fk_occupancy_flat
        FOREIGN KEY (Flat_ID) REFERENCES Flat(Flat_ID)
) ENGINE=InnoDB;

CREATE TABLE Parking_Slot (
    Parking_ID INT PRIMARY KEY AUTO_INCREMENT,
    Resident_ID INT NULL,
    Slot_Number VARCHAR(20) NOT NULL UNIQUE,
    Parking_Type VARCHAR(20) NOT NULL,
    Location VARCHAR(100),
    Status VARCHAR(20) NOT NULL
        CHECK (Status IN ('Available','Assigned','Under Maintenance')),
    CONSTRAINT fk_parking_resident
        FOREIGN KEY (Resident_ID) REFERENCES Resident(Resident_ID)
) ENGINE=InnoDB;

CREATE TABLE Maintenance_Bill (
    Bill_ID INT PRIMARY KEY AUTO_INCREMENT,
    Flat_ID INT NOT NULL,
    Billing_Period VARCHAR(20) NOT NULL,
    Amount DECIMAL(10,2) NOT NULL CHECK (Amount >= 0),
    Due_Date DATE NOT NULL,
    Bill_Status VARCHAR(20) NOT NULL
        CHECK (Bill_Status IN ('Pending','Partially Paid','Paid','Overdue')),
    UNIQUE (Flat_ID, Billing_Period),
    CONSTRAINT fk_bill_flat
        FOREIGN KEY (Flat_ID) REFERENCES Flat(Flat_ID)
) ENGINE=InnoDB;

CREATE TABLE Payment (
    Payment_ID INT PRIMARY KEY AUTO_INCREMENT,
    Bill_ID INT NOT NULL,
    Payment_Date DATE,
    Amount DECIMAL(10,2) NOT NULL CHECK (Amount > 0),
    Payment_Method VARCHAR(30),
    Payment_Status VARCHAR(20) NOT NULL
        CHECK (Payment_Status IN ('Pending','Paid','Failed','Refunded')),
    CONSTRAINT fk_payment_bill
        FOREIGN KEY (Bill_ID) REFERENCES Maintenance_Bill(Bill_ID)
) ENGINE=InnoDB;

CREATE TABLE Complaint (
    Complaint_ID INT PRIMARY KEY AUTO_INCREMENT,
    Resident_ID INT NOT NULL,
    Category VARCHAR(50) NOT NULL,
    Description TEXT NOT NULL,
    Complaint_Date DATE NOT NULL,
    Priority VARCHAR(15) NOT NULL
        CHECK (Priority IN ('Low','Medium','High','Urgent')),
    Status VARCHAR(20) NOT NULL
        CHECK (Status IN ('Open','In Progress','Resolved','Closed')),
    CONSTRAINT fk_complaint_resident
        FOREIGN KEY (Resident_ID) REFERENCES Resident(Resident_ID)
) ENGINE=InnoDB;

CREATE TABLE Visitor (
    Visitor_ID INT PRIMARY KEY AUTO_INCREMENT,
    Visitor_Name VARCHAR(100) NOT NULL,
    Phone VARCHAR(20),
    Purpose VARCHAR(150)
) ENGINE=InnoDB;

CREATE TABLE Visitor_Visit (
    Visit_ID INT PRIMARY KEY AUTO_INCREMENT,
    Resident_ID INT NOT NULL,
    Visitor_ID INT NOT NULL,
    Visit_Date DATE NOT NULL,
    Entry_Time TIME NOT NULL,
    Exit_Time TIME,
    Approval_Status VARCHAR(20) NOT NULL
        CHECK (Approval_Status IN ('Pending','Approved','Denied','Completed')),
    CHECK (Exit_Time IS NULL OR Exit_Time >= Entry_Time),
    CONSTRAINT fk_visit_resident
        FOREIGN KEY (Resident_ID) REFERENCES Resident(Resident_ID),
    CONSTRAINT fk_visit_visitor
        FOREIGN KEY (Visitor_ID) REFERENCES Visitor(Visitor_ID)
) ENGINE=InnoDB;

CREATE TABLE Amenity (
    Amenity_ID INT PRIMARY KEY AUTO_INCREMENT,
    Amenity_Name VARCHAR(80) NOT NULL UNIQUE,
    Location VARCHAR(100),
    Capacity SMALLINT NOT NULL CHECK (Capacity > 0),
    Booking_Charge DECIMAL(10,2) NOT NULL DEFAULT 0
        CHECK (Booking_Charge >= 0),
    Status VARCHAR(20) NOT NULL
        CHECK (Status IN ('Available','Unavailable','Under Maintenance'))
) ENGINE=InnoDB;

CREATE TABLE Amenity_Booking (
    Booking_ID INT PRIMARY KEY AUTO_INCREMENT,
    Resident_ID INT NOT NULL,
    Amenity_ID INT NOT NULL,
    Booking_Date DATE NOT NULL,
    Start_Time TIME NOT NULL,
    End_Time TIME NOT NULL,
    Booking_Status VARCHAR(20) NOT NULL
        CHECK (Booking_Status IN ('Requested','Confirmed','Cancelled','Completed')),
    CHECK (End_Time > Start_Time),
    CONSTRAINT fk_booking_resident
        FOREIGN KEY (Resident_ID) REFERENCES Resident(Resident_ID),
    CONSTRAINT fk_booking_amenity
        FOREIGN KEY (Amenity_ID) REFERENCES Amenity(Amenity_ID)
) ENGINE=InnoDB;

-- ============================================================
-- PHASE 3: SAMPLE DATA (same sample records as submitted phase)
-- ============================================================

INSERT INTO Society VALUES
(1,'Green Valley Society','Rajpura, Punjab','2018-04-12','01762-220001');

INSERT INTO Tower VALUES
(1,1,'A',12,48),
(2,1,'B',10,40);

INSERT INTO Flat VALUES
(101,1,'A-101',1,'2BHK',1100.00,'Occupied'),
(102,1,'A-102',1,'3BHK',1450.00,'Vacant'),
(201,2,'B-201',2,'2BHK',1125.00,'Occupied');

INSERT INTO Resident VALUES
(1,'Aarav','Sharma','9876500001','aarav@example.com','Owner'),
(2,'Meera','Kaur','9876500002','meera@example.com','Tenant');

INSERT INTO Property_Occupancy VALUES
(1,1,101,'Owner','2024-01-01',NULL,'Active'),
(2,2,201,'Tenant','2025-06-01',NULL,'Active');

INSERT INTO Parking_Slot VALUES
(1,1,'P-01','Covered','Basement Level 1','Assigned'),
(2,NULL,'P-02','Open','Ground Level','Available');

INSERT INTO Maintenance_Bill VALUES
(1,101,'2026-11',2500.00,'2026-11-30','Partially Paid'),
(2,201,'2026-11',2800.00,'2026-11-30','Pending');

INSERT INTO Payment VALUES
(1,1,'2026-11-10',1000.00,'UPI','Paid'),
(2,1,'2026-11-18',500.00,'Bank Transfer','Paid');

INSERT INTO Complaint VALUES
(1,1,'Plumbing','Water leakage in kitchen','2026-11-12','Medium','In Progress'),
(2,2,'Lift','Lift stopped on second floor','2026-11-15','High','Open');

INSERT INTO Visitor VALUES
(1,'Rohan Verma','9876500010','Personal visit'),
(2,'Courier Agent','9876500011','Parcel delivery');

INSERT INTO Visitor_Visit VALUES
(1,1,1,'2026-11-20','10:00:00','11:00:00','Completed'),
(2,2,2,'2026-11-21','14:30:00',NULL,'Approved');

INSERT INTO Amenity VALUES
(1,'Clubhouse','Near Tower A',80,500.00,'Available'),
(2,'Swimming Pool','Central Area',30,200.00,'Available');

INSERT INTO Amenity_Booking VALUES
(1,1,1,'2026-11-25','17:00:00','19:00:00','Confirmed'),
(2,2,2,'2026-11-26','08:00:00','09:00:00','Requested');

-- ============================================================
-- PHASE 4: STORED PROCEDURES, CURSORS, FUNCTIONS AND TRIGGERS
-- ============================================================

DELIMITER $$

-- Procedure 1: Record a maintenance payment with transaction/handlers.
CREATE PROCEDURE Record_Maintenance_Payment(
    IN p_Bill_ID INT,
    IN p_Payment_ID INT,
    IN p_Payment_Date DATE,
    IN p_Amount DECIMAL(10,2),
    IN p_Payment_Method VARCHAR(30),
    OUT p_Message VARCHAR(255)
)
BEGIN
    DECLARE v_bill_amount DECIMAL(10,2);
    DECLARE v_paid_total DECIMAL(10,2);

    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        ROLLBACK;
        SET p_Message = 'Error: Duplicate Payment_ID';
    END;

    DECLARE EXIT HANDLER FOR 1452
    BEGIN
        ROLLBACK;
        SET p_Message = 'Error: Bill_ID does not exist';
    END;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        IF p_Message IS NULL OR p_Message = '' THEN
            SET p_Message = 'Error: Payment transaction failed';
        END IF;
    END;

    SET p_Message = '';

    IF p_Amount IS NULL OR p_Amount <= 0 THEN
        SET p_Message = 'Error: Payment amount must be greater than zero';
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid payment amount';
    END IF;

    START TRANSACTION;

    SELECT Amount INTO v_bill_amount
    FROM Maintenance_Bill
    WHERE Bill_ID = p_Bill_ID
    FOR UPDATE;

    IF v_bill_amount IS NULL THEN
        SET p_Message = 'Error: Maintenance bill not found';
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Maintenance bill not found';
    END IF;

    SELECT COALESCE(SUM(Amount), 0.00) INTO v_paid_total
    FROM Payment
    WHERE Bill_ID = p_Bill_ID AND Payment_Status = 'Paid';

    IF v_paid_total + p_Amount > v_bill_amount THEN
        SET p_Message = 'Error: Payment exceeds outstanding bill balance';
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment exceeds bill balance';
    END IF;

    INSERT INTO Payment
        (Payment_ID, Bill_ID, Payment_Date, Amount, Payment_Method, Payment_Status)
    VALUES
        (p_Payment_ID, p_Bill_ID, p_Payment_Date, p_Amount, p_Payment_Method, 'Paid');

    SET v_paid_total = v_paid_total + p_Amount;

    UPDATE Maintenance_Bill
    SET Bill_Status = CASE
        WHEN v_paid_total >= v_bill_amount THEN 'Paid'
        ELSE 'Partially Paid'
    END
    WHERE Bill_ID = p_Bill_ID;

    COMMIT;
    SET p_Message = CONCAT('Payment #', p_Payment_ID, ' recorded successfully');
END$$

-- Procedure 2: Validate and update a complaint status.
CREATE PROCEDURE Update_Complaint_Status(
    IN p_Complaint_ID INT,
    IN p_New_Status VARCHAR(20),
    OUT p_Message VARCHAR(255)
)
BEGIN
    DECLARE v_exists INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF p_Message IS NULL OR p_Message = '' THEN
            SET p_Message = 'Error: Complaint status update failed';
        END IF;
    END;

    SET p_Message = '';

    IF p_New_Status NOT IN ('Open','In Progress','Resolved','Closed')
       OR p_New_Status IS NULL THEN
        SET p_Message = 'Error: Invalid complaint status';
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Status must be Open, In Progress, Resolved or Closed';
    END IF;

    SELECT COUNT(*) INTO v_exists
    FROM Complaint
    WHERE Complaint_ID = p_Complaint_ID;

    IF v_exists = 0 THEN
        SET p_Message = 'Error: Complaint_ID does not exist';
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Complaint not found';
    END IF;

    UPDATE Complaint
    SET Status = p_New_Status
    WHERE Complaint_ID = p_Complaint_ID;

    SET p_Message = CONCAT(
        'Complaint #', p_Complaint_ID, ' status changed to ', p_New_Status
    );
END$$

-- Cursor Procedure 1: Process every maintenance bill row by row.
CREATE PROCEDURE Generate_Bill_Balance_Report()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_bill_id INT;
    DECLARE v_flat_id INT;
    DECLARE v_period VARCHAR(20);
    DECLARE v_amount DECIMAL(10,2);
    DECLARE v_paid DECIMAL(10,2);
    DECLARE v_balance DECIMAL(10,2);
    DECLARE v_label VARCHAR(20);

    DECLARE bill_cursor CURSOR FOR
        SELECT Bill_ID, Flat_ID, Billing_Period, Amount
        FROM Maintenance_Bill
        ORDER BY Bill_ID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS Bill_Balance_Report;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS Bill_Balance_Report;
    CREATE TEMPORARY TABLE Bill_Balance_Report (
        Bill_ID INT,
        Flat_ID INT,
        Billing_Period VARCHAR(20),
        Bill_Amount DECIMAL(10,2),
        Paid_Amount DECIMAL(10,2),
        Balance DECIMAL(10,2),
        Balance_Status VARCHAR(20)
    );

    OPEN bill_cursor;

    bill_loop: LOOP
        FETCH bill_cursor
        INTO v_bill_id, v_flat_id, v_period, v_amount;

        IF v_done = 1 THEN
            LEAVE bill_loop;
        END IF;

        SELECT COALESCE(SUM(Amount), 0.00) INTO v_paid
        FROM Payment
        WHERE Bill_ID = v_bill_id AND Payment_Status = 'Paid';

        SET v_balance = GREATEST(0, v_amount - v_paid);

        IF v_balance = 0 THEN
            SET v_label = 'PAID';
        ELSEIF v_paid > 0 THEN
            SET v_label = 'PARTIAL';
        ELSE
            SET v_label = 'UNPAID';
        END IF;

        INSERT INTO Bill_Balance_Report
        VALUES (v_bill_id, v_flat_id, v_period, v_amount,
                v_paid, v_balance, v_label);
    END LOOP;

    CLOSE bill_cursor;

    SELECT * FROM Bill_Balance_Report ORDER BY Bill_ID;
    DROP TEMPORARY TABLE Bill_Balance_Report;
END$$

-- Cursor Procedure 2: Report Open and In Progress complaints row by row.
CREATE PROCEDURE Generate_Open_Complaints_Report()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_complaint_id INT;
    DECLARE v_resident_id INT;
    DECLARE v_name VARCHAR(110);
    DECLARE v_category VARCHAR(50);
    DECLARE v_priority VARCHAR(15);
    DECLARE v_status VARCHAR(20);
    DECLARE v_date DATE;

    DECLARE complaint_cursor CURSOR FOR
        SELECT c.Complaint_ID, c.Resident_ID,
               CONCAT(r.First_Name, ' ', r.Last_Name),
               c.Category, c.Priority, c.Status, c.Complaint_Date
        FROM Complaint c
        INNER JOIN Resident r ON c.Resident_ID = r.Resident_ID
        WHERE c.Status IN ('Open', 'In Progress')
        ORDER BY FIELD(c.Priority, 'Urgent', 'High', 'Medium', 'Low'),
                 c.Complaint_Date;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS Open_Complaints_Report;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS Open_Complaints_Report;
    CREATE TEMPORARY TABLE Open_Complaints_Report (
        Complaint_ID INT,
        Resident_ID INT,
        Resident_Name VARCHAR(110),
        Category VARCHAR(50),
        Priority VARCHAR(15),
        Complaint_Status VARCHAR(20),
        Complaint_Date DATE
    );

    OPEN complaint_cursor;

    complaint_loop: LOOP
        FETCH complaint_cursor
        INTO v_complaint_id, v_resident_id, v_name,
             v_category, v_priority, v_status, v_date;

        IF v_done = 1 THEN
            LEAVE complaint_loop;
        END IF;

        INSERT INTO Open_Complaints_Report
        VALUES (v_complaint_id, v_resident_id, v_name,
                v_category, v_priority, v_status, v_date);
    END LOOP;

    CLOSE complaint_cursor;

    SELECT * FROM Open_Complaints_Report
    ORDER BY FIELD(Priority, 'Urgent', 'High', 'Medium', 'Low'),
             Complaint_Date;

    DROP TEMPORARY TABLE Open_Complaints_Report;
END$$

-- Function 1: Calculate the outstanding balance of a bill.
CREATE FUNCTION Get_Maintenance_Bill_Balance(p_Bill_ID INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_bill_amount DECIMAL(10,2);
    DECLARE v_paid_amount DECIMAL(10,2);

    IF p_Bill_ID IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Bill_ID cannot be NULL';
    END IF;

    SELECT Amount INTO v_bill_amount
    FROM Maintenance_Bill
    WHERE Bill_ID = p_Bill_ID;

    IF v_bill_amount IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid Bill_ID: bill does not exist';
    END IF;

    SELECT COALESCE(SUM(Amount), 0.00) INTO v_paid_amount
    FROM Payment
    WHERE Bill_ID = p_Bill_ID AND Payment_Status = 'Paid';

    RETURN GREATEST(0.00, v_bill_amount - v_paid_amount);
END$$

-- Function 2: Return the standard charge for an amenity.
CREATE FUNCTION Get_Amenity_Booking_Charge(p_Amenity_ID INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_charge DECIMAL(10,2);

    IF p_Amenity_ID IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Amenity_ID cannot be NULL';
    END IF;

    SELECT Booking_Charge INTO v_charge
    FROM Amenity
    WHERE Amenity_ID = p_Amenity_ID;

    IF v_charge IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid Amenity_ID: amenity does not exist';
    END IF;

    RETURN v_charge;
END$$

-- Trigger 1: Reject non-positive payments and paid overpayments.
CREATE TRIGGER Validate_Payment_Before_Insert
BEFORE INSERT ON Payment
FOR EACH ROW
BEGIN
    DECLARE v_bill_amount DECIMAL(10,2);
    DECLARE v_already_paid DECIMAL(10,2);

    IF NEW.Amount IS NULL OR NEW.Amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment rejected: amount must be greater than zero';
    END IF;

    IF NEW.Payment_Status = 'Paid' THEN
        SELECT Amount INTO v_bill_amount
        FROM Maintenance_Bill
        WHERE Bill_ID = NEW.Bill_ID;

        IF v_bill_amount IS NULL THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Payment rejected: maintenance bill does not exist';
        END IF;

        SELECT COALESCE(SUM(Amount), 0.00) INTO v_already_paid
        FROM Payment
        WHERE Bill_ID = NEW.Bill_ID
          AND Payment_Status = 'Paid';

        IF v_already_paid + NEW.Amount > v_bill_amount THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Payment rejected: total paid would exceed bill amount';
        END IF;
    END IF;
END$$

-- Trigger 2: Synchronize bill status after a successful paid payment.
CREATE TRIGGER Update_Bill_Status_After_Payment_Insert
AFTER INSERT ON Payment
FOR EACH ROW
BEGIN
    DECLARE v_bill_amount DECIMAL(10,2);
    DECLARE v_paid_total DECIMAL(10,2);

    IF NEW.Payment_Status = 'Paid' THEN
        SELECT Amount INTO v_bill_amount
        FROM Maintenance_Bill
        WHERE Bill_ID = NEW.Bill_ID;

        SELECT COALESCE(SUM(Amount), 0.00) INTO v_paid_total
        FROM Payment
        WHERE Bill_ID = NEW.Bill_ID
          AND Payment_Status = 'Paid';

        UPDATE Maintenance_Bill
        SET Bill_Status = CASE
            WHEN v_paid_total >= v_bill_amount THEN 'Paid'
            WHEN v_paid_total > 0 THEN 'Partially Paid'
            ELSE 'Pending'
        END
        WHERE Bill_ID = NEW.Bill_ID;
    END IF;
END$$

DELIMITER ;

-- ============================================================
-- VERIFICATION QUERIES (safe to run after successful creation)
-- ============================================================

SHOW TABLES;
SHOW PROCEDURE STATUS WHERE Db = 'SocietyManagement';
SHOW FUNCTION STATUS WHERE Db = 'SocietyManagement';
SHOW TRIGGERS FROM SocietyManagement;

-- Phase 3 relationship/join checks.
SELECT f.Flat_Number, t.Tower_Name, s.Society_Name, f.Area, f.Status
FROM Flat f
JOIN Tower t ON f.Tower_ID = t.Tower_ID
JOIN Society s ON t.Society_ID = s.Society_ID;

SELECT r.First_Name, r.Last_Name, f.Flat_Number,
       o.Occupancy_Type, o.Start_Date, o.Status
FROM Property_Occupancy o
JOIN Resident r ON o.Resident_ID = r.Resident_ID
JOIN Flat f ON o.Flat_ID = f.Flat_ID;

SELECT b.Bill_ID, b.Billing_Period, b.Amount AS Bill_Amount,
       COALESCE(SUM(CASE WHEN p.Payment_Status = 'Paid'
                         THEN p.Amount ELSE 0 END),0) AS Paid_Amount,
       b.Amount - COALESCE(SUM(CASE WHEN p.Payment_Status = 'Paid'
                                    THEN p.Amount ELSE 0 END),0) AS Balance
FROM Maintenance_Bill b
LEFT JOIN Payment p ON b.Bill_ID = p.Bill_ID
GROUP BY b.Bill_ID, b.Billing_Period, b.Amount;

-- Phase 4 demonstration queries.
SELECT Get_Maintenance_Bill_Balance(1) AS Outstanding_Balance;
SELECT Bill_ID, Get_Maintenance_Bill_Balance(Bill_ID) AS Balance
FROM Maintenance_Bill ORDER BY Bill_ID;

SELECT Get_Amenity_Booking_Charge(1) AS Clubhouse_Charge;
SELECT Amenity_ID, Amenity_Name,
       Get_Amenity_Booking_Charge(Amenity_ID) AS Booking_Charge
FROM Amenity;

CALL Generate_Bill_Balance_Report();
CALL Generate_Open_Complaints_Report();

-- Procedure demonstrations are intentionally commented so the sample
-- dataset remains unchanged until you choose to run them.
-- CALL Update_Complaint_Status(1, 'Resolved', @complaint_msg);
-- SELECT @complaint_msg AS Message;
--
-- This adds Payment_ID 3 for Bill_ID 2 (which has no prior paid payment):
-- CALL Record_Maintenance_Payment(
--     2, 3, '2026-12-11', 1000.00, 'UPI', @payment_msg
-- );
-- SELECT @payment_msg AS Message;
-- SELECT Bill_ID, Amount, Bill_Status
-- FROM Maintenance_Bill WHERE Bill_ID = 2;

-- ============================================================
-- END OF SCRIPT
-- ============================================================
