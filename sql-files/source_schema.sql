-- Switch to PDB
ALTER SESSION SET CONTAINER = freepdb1;
SHOW CON_NAME;

-- Create the source schema/user
CREATE USER APP_USER IDENTIFIED BY "apppass";
ALTER USER APP_USER QUOTA UNLIMITED ON USERS; 
GRANT CONNECT, RESOURCE TO APP_USER;

-- Create 2 tables
CREATE TABLE APP_USER.orders (
     account_id NUMBER NOT NULL,
     order_id NUMBER PRIMARY KEY,
     symbol VARCHAR2(2000) NOT NULL,
     order_started TIMESTAMP(6) NOT NULL,
     order_completed DATE,
     total_shares_purchased NUMBER,
     total_cost_of_order NUMBER(10,2)
 );

CREATE INDEX APP_USER.orders_account_id ON APP_USER.orders (account_id);
CREATE INDEX APP_USER.orders_symbol ON APP_USER.orders (symbol);

CREATE TABLE APP_USER.order_fills (
    fill_id NUMBER PRIMARY KEY,
    order_id NUMBER NOT NULL,
    account_id NUMBER NOT NULL,
    symbol VARCHAR2(2000) NOT NULL,
    fill_time TIMESTAMP(6) NOT NULL,
    shares_filled NUMBER,
    total_cost_of_fill NUMBER(10,2),
    price_at_time_of_fill NUMBER(10,2)
);

CREATE INDEX APP_USER.order_fills_order_id ON APP_USER.order_fills (order_id);
CREATE INDEX APP_USER.order_fills_account_id ON APP_USER.order_fills (account_id);

-- Create sequences for populating PK values
CREATE SEQUENCE APP_USER.order_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE APP_USER.order_fill_seq START WITH 1 INCREMENT BY 1;

-- Create triggers to perform the PK population
CREATE OR REPLACE TRIGGER APP_USER.order_set_id 
BEFORE INSERT ON APP_USER.orders 
FOR EACH ROW
BEGIN
  SELECT APP_USER.order_seq.NEXTVAL
  INTO   :new.order_id
  FROM   dual;
END;
/

CREATE OR REPLACE TRIGGER APP_USER.order_fill_set_id 
BEFORE INSERT ON APP_USER.order_fills 
FOR EACH ROW
BEGIN
  SELECT APP_USER.order_fill_seq.NEXTVAL
  INTO   :new.fill_id
  FROM   dual;
END;
/

-- Insert some initial data - 100 rows in each table
INSERT INTO APP_USER.orders (
    account_id, symbol, order_started,
    order_completed, total_shares_purchased, total_cost_of_order)
    SELECT 1,'ORCL',sysdate,NULL,100,238.98
      FROM all_objects WHERE rownum <= 100;

INSERT INTO APP_USER.order_fills (order_id, account_id, symbol, fill_time) 
    SELECT order_id, account_id, symbol, sysdate
      FROM APP_USER.orders; 

COMMIT;

CREATE OR REPLACE VIEW APP_USER.orcl_order_fills_view
AS
  SELECT o.order_id, o.order_started, f.fill_id, f.shares_filled, f.fill_time
    FROM APP_USER.orders o, APP_USER.order_fills f
   WHERE f.order_id = o.order_id
     AND o.symbol = 'ORCL';

exit