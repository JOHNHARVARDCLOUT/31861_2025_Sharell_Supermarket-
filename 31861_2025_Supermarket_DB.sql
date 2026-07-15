CREATE TABLE Roles (
    RoleID NUMBER PRIMARY KEY,
    RoleName VARCHAR2(50) NOT NULL UNIQUE
);
CREATE TABLE Users (
    UserID NUMBER PRIMARY KEY,
    FullName VARCHAR2(100) NOT NULL,
    Username VARCHAR2(50) NOT NULL UNIQUE,
    Password VARCHAR2(100) NOT NULL,
    RoleID NUMBER NOT NULL,
    CONSTRAINT FK_Users_Roles
        FOREIGN KEY (RoleID)
        REFERENCES Roles(RoleID)
);
CREATE TABLE Customers (
    CustomerID NUMBER PRIMARY KEY,
    FirstName VARCHAR2(50) NOT NULL,
    LastName VARCHAR2(50) NOT NULL,
    Phone VARCHAR2(20) UNIQUE,
    Email VARCHAR2(100) UNIQUE
);
CREATE TABLE Suppliers (
    SupplierID NUMBER PRIMARY KEY,
    SupplierName VARCHAR2(100) NOT NULL,
    ContactPerson VARCHAR2(100),
    Phone VARCHAR2(20),
    Email VARCHAR2(100),
    Address VARCHAR2(150)
);
CREATE TABLE Categories (
    CategoryID NUMBER PRIMARY KEY,
    CategoryName VARCHAR2(100) NOT NULL UNIQUE
);
CREATE TABLE Products (
    ProductID NUMBER PRIMARY KEY,
    ProductName VARCHAR2(100) NOT NULL,
    CategoryID NUMBER NOT NULL,
    SupplierID NUMBER NOT NULL,
    Price NUMBER(10,2) CHECK (Price > 0),
    QuantityInStock NUMBER DEFAULT 0 CHECK (QuantityInStock >= 0),
    CONSTRAINT FK_Product_Category
        FOREIGN KEY (CategoryID)
        REFERENCES Categories(CategoryID),
    CONSTRAINT FK_Product_Supplier
        FOREIGN KEY (SupplierID)
        REFERENCES Suppliers(SupplierID)
);
CREATE TABLE Sales (
    SaleID NUMBER PRIMARY KEY,
    CustomerID NUMBER NOT NULL,
    UserID NUMBER NOT NULL,
    SaleDate DATE DEFAULT SYSDATE,
    TotalAmount NUMBER(10,2),
    CONSTRAINT FK_Sales_Customer
        FOREIGN KEY (CustomerID)
        REFERENCES Customers(CustomerID),
    CONSTRAINT FK_Sales_User
        FOREIGN KEY (UserID)
        REFERENCES Users(UserID)
);
CREATE TABLE SaleDetails (
    SaleDetailID NUMBER PRIMARY KEY,
    SaleID NUMBER NOT NULL,
    ProductID NUMBER NOT NULL,
    Quantity NUMBER CHECK (Quantity > 0),
    UnitPrice NUMBER(10,2),
    SubTotal NUMBER(10,2),
    CONSTRAINT FK_SD_Sale
        FOREIGN KEY (SaleID)
        REFERENCES Sales(SaleID),
    CONSTRAINT FK_SD_Product
        FOREIGN KEY (ProductID)
        REFERENCES Products(ProductID)
);
CREATE TABLE Payments (
    PaymentID NUMBER PRIMARY KEY,
    SaleID NUMBER UNIQUE,
    PaymentMethod VARCHAR2(30)
        CHECK (PaymentMethod IN ('Cash','Card','Mobile Money')),
    AmountPaid NUMBER(10,2),
    PaymentDate DATE,
    CONSTRAINT FK_Payment_Sale
        FOREIGN KEY (SaleID)
        REFERENCES Sales(SaleID)
);
CREATE TABLE AuditLog (
    AuditID NUMBER PRIMARY KEY,
    UserID NUMBER,
    ActionPerformed VARCHAR2(50),
    TableName VARCHAR2(50),
    ActionDate DATE DEFAULT SYSDATE,
    CONSTRAINT FK_Audit_User
        FOREIGN KEY (UserID)
        REFERENCES Users(UserID)
);

SELECT table_name
FROM user_tables;

CREATE OR REPLACE PROCEDURE Add_Product(
    p_ProductID NUMBER,
    p_ProductName VARCHAR2,
    p_CategoryID NUMBER,
    p_SupplierID NUMBER,
    p_Price NUMBER,
    p_Quantity NUMBER
)
AS
BEGIN
    INSERT INTO Products
    VALUES (
        p_ProductID,
        p_ProductName,
        p_CategoryID,
        p_SupplierID,
        p_Price,
        p_Quantity
    );

    COMMIT;
END;
/
BEGIN
    Add_Product(
        101,
        'Rice 5kg',
        1,
        1,
        25000,
        50
    );
END;
/
CREATE OR REPLACE FUNCTION Calculate_Total(
    p_Quantity NUMBER,
    p_Price NUMBER
)
RETURN NUMBER
AS
BEGIN
    RETURN p_Quantity * p_Price;
END;
/
CREATE OR REPLACE PACKAGE Supermarket_Package AS

    PROCEDURE Add_Product(
        p_ProductID NUMBER,
        p_ProductName VARCHAR2,
        p_CategoryID NUMBER,
        p_SupplierID NUMBER,
        p_Price NUMBER,
        p_Quantity NUMBER
    );

    FUNCTION Calculate_Total(
        p_Quantity NUMBER,
        p_Price NUMBER
    ) RETURN NUMBER;

END Supermarket_Package;
/
CREATE OR REPLACE PACKAGE BODY Supermarket_Package AS

PROCEDURE Add_Product(
    p_ProductID NUMBER,
    p_ProductName VARCHAR2,
    p_CategoryID NUMBER,
    p_SupplierID NUMBER,
    p_Price NUMBER,
    p_Quantity NUMBER
)
AS
BEGIN
    INSERT INTO Products
    VALUES(
        p_ProductID,
        p_ProductName,
        p_CategoryID,
        p_SupplierID,
        p_Price,
        p_Quantity
    );
END;

FUNCTION Calculate_Total(
    p_Quantity NUMBER,
    p_Price NUMBER
)
RETURN NUMBER
AS
BEGIN
    RETURN p_Quantity * p_Price;
END;

END Supermarket_Package;
/
SET SERVEROUTPUT ON;

DECLARE

CURSOR ProductCursor IS
SELECT ProductName,
       QuantityInStock
FROM Products;

v_Name Products.ProductName%TYPE;
v_Qty Products.QuantityInStock%TYPE;

BEGIN

OPEN ProductCursor;

LOOP

FETCH ProductCursor
INTO v_Name,v_Qty;

EXIT WHEN ProductCursor%NOTFOUND;

DBMS_OUTPUT.PUT_LINE(
v_Name || ' : ' || v_Qty);

END LOOP;

CLOSE ProductCursor;

END;
/
DECLARE

v_Total NUMBER;

BEGIN

v_Total := Calculate_Total(5,25000);

DBMS_OUTPUT.PUT_LINE(v_Total);

EXCEPTION

WHEN OTHERS THEN

DBMS_OUTPUT.PUT_LINE(SQLERRM);

END;
/
INSERT INTO Categories
VALUES(5,'Beverages');

COMMIT;
INSERT INTO Categories
VALUES(6,'Frozen Foods');

ROLLBACK;
INSERT INTO Customers
VALUES(
1,
'John',
'Doe',
'0788123456',
'john@gmail.com'
);
UPDATE Products
SET Price = 27000
WHERE ProductID = 101;
DELETE FROM Customers
WHERE CustomerID = 1;
SELECT *
FROM Products;

CREATE OR REPLACE TRIGGER trg_product_compound
FOR INSERT ON Products
COMPOUND TRIGGER

    v_count NUMBER := 0;

    BEFORE EACH ROW IS
    BEGIN
        v_count := v_count + 1;
    END BEFORE EACH ROW;

    AFTER STATEMENT IS
    BEGIN
        DBMS_OUTPUT.PUT_LINE(v_count || ' product(s) inserted.');
    END AFTER STATEMENT;

END trg_product_compound;
/

SET SERVEROUTPUT ON;

INSERT INTO Products
VALUES
(
    103,
    'Cooking Oil',
    1,
    1,
    12000,
    40
);

COMMIT;

SELECT *
FROM Products
WHERE ProductID = 103;

CREATE OR REPLACE TRIGGER trg_business_rules
BEFORE INSERT OR UPDATE OR DELETE ON Products
DECLARE
    v_day VARCHAR2(10);
BEGIN
    v_day := TRIM(TO_CHAR(SYSDATE, 'DAY'));

    IF v_day IN ('MONDAY','TUESDAY','WEDNESDAY',
                 'THURSDAY','FRIDAY') THEN
        RAISE_APPLICATION_ERROR(
            -20001,
            'Transactions are not allowed on weekdays.'
        );
    END IF;
END;
/

INSERT INTO Products
VALUES
(
    104,
    'Milk',
    1,
    1,
    1800,
    25
);


INSERT INTO PublicHolidays
VALUES
(
    1,
    'Independence Day',
    DATE '2026-07-01'
);

COMMIT;

CREATE OR REPLACE TRIGGER trg_business_rules
BEFORE INSERT OR UPDATE OR DELETE ON Products
DECLARE
    v_day VARCHAR2(10);
    v_count NUMBER;
BEGIN
    v_day := TRIM(TO_CHAR(SYSDATE,'DAY'));

    SELECT COUNT(*)
    INTO v_count
    FROM PublicHolidays
    WHERE HolidayDate = TRUNC(SYSDATE);

    IF v_day IN ('MONDAY','TUESDAY','WEDNESDAY',
                 'THURSDAY','FRIDAY') THEN
        RAISE_APPLICATION_ERROR(
            -20001,
            'Transactions are not allowed on weekdays.'
        );
    ELSIF v_count > 0 THEN
        RAISE_APPLICATION_ERROR(
            -20002,
            'Transactions are not allowed on public holidays.'
        );
    END IF;
END;
/

SELECT *
FROM AuditLog;