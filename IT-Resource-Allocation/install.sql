PROMPT ========================================
PROMPT INSTALL - ORACLE DATABASE OBJECTS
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
COLUMN object_name FORMAT A30
COLUMN object_type FORMAT A16
COLUMN status FORMAT A10

DECLARE
    v_existing NUMBER;
BEGIN
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') IN ('SYS', 'SYSTEM')
        OR SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') <> SYS_CONTEXT('USERENV', 'SESSION_USER') THEN
        RAISE_APPLICATION_ERROR(-20190, 'Connect directly to a dedicated application schema.');
    END IF;
    SELECT COUNT(*) INTO v_existing
    FROM user_objects
    WHERE object_name IN (
        'DEPARTMENT', 'EMPLOYEE', 'RESOURCE_CATEGORY', 'ANNUAL_BUDGET',
        'RESOURCE_REQUEST', 'HOD_REVIEW', 'EVALUATION_RULE', 'EVALUATION',
        'RULE_RESULT', 'BUDGET_TRANSACTION', 'DECISION_LOG', 'ESCALATION',
        'SEQ_DEPARTMENT', 'SEQ_EMPLOYEE', 'SEQ_CATEGORY', 'SEQ_BUDGET',
        'SEQ_REQUEST', 'SEQ_REVIEW', 'SEQ_RULE', 'SEQ_EVALUATION',
        'SEQ_RESULT', 'SEQ_TRANSACTION', 'SEQ_LOG', 'SEQ_ESCALATION',
        'GET_AVAILABLE_BUDGET', 'CALCULATE_SCORE', 'SUBMIT_REQUEST', 'REVIEW_REQUEST',
        'EVALUATE_REQUEST', 'PENDING_REQUEST_REPORT', 'TRG_REQUEST_STATUS', 'RESOURCE_REQUEST_PKG',
        'REQUEST_DETAILS_VIEW', 'IDX_REQUEST_EMPLOYEE', 'REQ_DETAILS'
    );
    IF v_existing <> 0 THEN
        RAISE_APPLICATION_ERROR(-20191, 'Project object names already exist. Use a fresh application schema.');
    END IF;
END;
/

@@database/01_schema_and_seed.sql
@@database/02_verify_setup.sql
@@database/03_budget_scoring_functions.sql
@@database/04_request_lifecycle.sql
@@database/05_evaluation_engine.sql
@@database/06_trigger_and_package.sql
@@database/07_reporting_objects.sql

PROMPT Installation verified. Run @demo.sql to execute the classroom demonstration.
