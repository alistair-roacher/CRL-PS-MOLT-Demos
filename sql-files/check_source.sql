SELECT force_logging, supplemental_log_data_min, supplemental_log_data_pk FROM v$database;
ALTER SESSION SET CONTAINER = freepdb1;
DESC APP_USER.orders
DESC APP_USER.order_fills
exit
