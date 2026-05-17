CREATE DATABASE RikkeiClinicDB;
USE RikkeiClinicDB;

CREATE TABLE Patients (
    patient_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL
);

CREATE TABLE Services (
    service_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    price DECIMAL(18,2) NOT NULL
);

CREATE TABLE Wallets (
    patient_id INT PRIMARY KEY,
    balance DECIMAL(18,2) NOT NULL DEFAULT 0,
    status VARCHAR(20) NOT NULL DEFAULT 'Active',
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
);

CREATE TABLE Service_Usages (
    usage_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    service_id INT NOT NULL,
    actual_price DECIMAL(18,2) DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id),
    FOREIGN KEY (service_id) REFERENCES Services(service_id)
);

INSERT INTO Patients (patient_id, full_name)
VALUES
(1, 'Nguyen Van An'),
(2, 'Tran Thi Binh'),
(3, 'Le Hoang Cuong');

INSERT INTO Services (service_id, name, price)
VALUES
(1, 'Sieu am o bung', 200000.00),
(2, 'Xet nghiem mau', 150000.00),
(3, 'Chup X-Quang', 250000.00);

INSERT INTO Wallets (patient_id, balance, status)
VALUES
(1, 500000.00, 'Active'),     
(2, 50000.00, 'Active'),     
(3, 1000000.00, 'Inactive');  

-- 1. Sự kiện kích hoạt
-- Trigger dùng:
-- BEFORE INSERT ON Service_Usages

-- Lý do:
-- Cần kiểm tra dữ liệu trước khi lưu
-- Có thể chặn giao dịch nếu ví bị khóa hoặc không đủ tiền
-- Có thể tự động gán actual_price trước khi INSERT

-- 2. Các biến cục bộ cần dùng
-- v_service_price:
-- Hứng giá dịch vụ từ bảng Services

-- v_wallet_balance:
-- Hứng số dư ví hiện tại

-- v_wallet_status:
-- Hứng trạng thái ví (Active / Inactive)

DELIMITER //

CREATE TRIGGER AutoDeductWallet
BEFORE INSERT ON Service_Usages
FOR EACH ROW
BEGIN

    DECLARE v_service_price DECIMAL(18,2);
    DECLARE v_wallet_balance DECIMAL(18,2);
    DECLARE v_wallet_status VARCHAR(20);

    SELECT price
    INTO v_service_price
    FROM Services
    WHERE service_id = NEW.service_id;

    SELECT balance, status
    INTO v_wallet_balance, v_wallet_status
    FROM Wallets
    WHERE patient_id = NEW.patient_id;

    IF v_wallet_status = 'Inactive' THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'Thất bại: Ví trả trước đang bị khóa';

    END IF;

    IF v_wallet_balance < v_service_price THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'Thất bại: Số dư ví không đủ để thanh toán';

    END IF;

    SET NEW.actual_price = v_service_price;

    UPDATE Wallets
    SET balance = balance - v_service_price
    WHERE patient_id = NEW.patient_id;

END //

DELIMITER ;

INSERT INTO Service_Usages (patient_id, service_id)
VALUES (1, 1);

SELECT *
FROM Wallets
WHERE patient_id = 1;

SELECT *
FROM Service_Usages;

INSERT INTO Service_Usages (patient_id, service_id)
VALUES (3, 1);

-- Kết quả:
-- ERROR 1644 (45000):
-- Thất bại: Ví trả trước đang bị khóa


INSERT INTO Service_Usages (patient_id, service_id)
VALUES (2, 1);

-- Kết quả:
-- ERROR 1644 (45000):
-- Thất bại: Số dư ví không đủ để thanh toán