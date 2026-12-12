PROMPT ========================================
PROMPT IT RESOURCE ALLOCATION - DATABASE SETUP
PROMPT ========================================

WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET SERVEROUTPUT ON SIZE UNLIMITED
SET AUTOCOMMIT OFF
SET DEFINE OFF
SET SQLBLANKLINES OFF
SET LINESIZE 180
SET PAGESIZE 50
COLUMN object_name FORMAT A30
COLUMN object_type FORMAT A16
COLUMN status FORMAT A10

DECLARE
    v_existing_name user_objects.object_name%TYPE;
BEGIN
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') IN ('SYS', 'SYSTEM')
       OR SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') <> SYS_CONTEXT('USERENV', 'SESSION_USER') THEN
        RAISE_APPLICATION_ERROR(-20190, 'Connect directly to a dedicated project schema.');
    END IF;
    SELECT MIN(object_name) INTO v_existing_name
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
    IF v_existing_name IS NOT NULL THEN
        RAISE_APPLICATION_ERROR(-20191, 'Project object name already exists: ' || v_existing_name
            || '. Use a fresh project schema or review cleanup.sql.');
    END IF;
END;
/

@@database/01_schema.sql
@@database/02_scoring.sql
@@database/03_requests.sql
@@database/04_evaluation.sql
@@database/05_controls.sql
@@database/06_reporting.sql

WHENEVER SQLERROR CONTINUE NONE
WHENEVER OSERROR CONTINUE NONE
PROMPT Setup complete. Run @verify.sql to check the database.
