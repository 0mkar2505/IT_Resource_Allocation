PROMPT ========================================
PROMPT DEMO - REQUEST WORKFLOW AND REPORTING
PROMPT ========================================

WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET AUTOCOMMIT OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF
SET SQLBLANKLINES OFF
SET LINESIZE 180
SET PAGESIZE 50
SET TRIMSPOOL ON
SET TAB OFF

DECLARE
    v_requests NUMBER;
BEGIN
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') IN ('SYS', 'SYSTEM')
        OR SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') <> SYS_CONTEXT('USERENV', 'SESSION_USER') THEN
        RAISE_APPLICATION_ERROR(-20190, 'Connect directly to a dedicated application schema.');
    END IF;
    SELECT COUNT(*) INTO v_requests FROM resource_request;
    IF v_requests <> 0 THEN
        RAISE_APPLICATION_ERROR(-20192, 'The demonstration requires an installed schema with no resource requests.');
    END IF;
END;
/

@@demo/08_request_workflow.sql

PROMPT For detailed reports, run @demo/11_report_queries.sql.
