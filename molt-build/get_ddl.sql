set long 100000 pages 0 lines 200 feedback off head off echo off term off verify off space 0 longc 500
spool schema.sql
select dbms_metadata. get_ddl('TABLE', table_name)||';' from user_tables;
select dbms_metadata. get_ddl('INDEX', index_name)||';' from user_indexes;
select dbms_metadata. get_ddl('SEQUENCE', sequence_name)||';' from user_sequences;
select dbms_metadata. get_ddl('TRIGGER', trigger_name)||';' from user_triggers;
select dbms_metadata. get_ddl('VIEW', view_name)||';' from user_views;
spool off
exit