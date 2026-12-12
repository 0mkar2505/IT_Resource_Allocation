PROMPT ========================================
PROMPT IT RESOURCE ALLOCATION - CLEAN UP PROJECT OBJECTS
PROMPT ========================================

WHENEVER SQLERROR CONTINUE NONE
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 120
SET PAGESIZE 50
SET DEFINE ON
SET VERIFY OFF
SET SQLBLANKLINES OFF

SHOW USER
SHOW CON_NAME
COLUMN object_type FORMAT A16
COLUMN object_name FORMAT A30

PROMPT Review these project object names and confirm that they belong to this project.
SELECT object_type, object_name
FROM user_objects
WHERE oracle_maintained = 'N'
  AND ((object_type = 'SYNONYM' AND object_name = 'REQ_DETAILS')
       OR (object_type = 'VIEW' AND object_name = 'REQUEST_DETAILS_VIEW')
       OR (object_type = 'INDEX' AND object_name = 'IDX_REQUEST_EMPLOYEE')
       OR (object_type IN ('PACKAGE', 'PACKAGE BODY') AND object_name = 'RESOURCE_REQUEST_PKG')
       OR (object_type = 'TRIGGER' AND object_name = 'TRG_REQUEST_STATUS')
       OR (object_type = 'PROCEDURE' AND object_name IN ('PENDING_REQUEST_REPORT', 'EVALUATE_REQUEST', 'REVIEW_REQUEST', 'SUBMIT_REQUEST'))
       OR (object_type = 'FUNCTION' AND object_name IN ('CALCULATE_SCORE', 'GET_AVAILABLE_BUDGET'))
       OR (object_type = 'TABLE' AND object_name IN (
          'ESCALATION', 'DECISION_LOG', 'BUDGET_TRANSACTION', 'RULE_RESULT',
          'EVALUATION', 'EVALUATION_RULE', 'HOD_REVIEW', 'RESOURCE_REQUEST',
          'ANNUAL_BUDGET', 'RESOURCE_CATEGORY', 'EMPLOYEE', 'DEPARTMENT'))
       OR (object_type = 'SEQUENCE' AND object_name IN (
          'SEQ_ESCALATION', 'SEQ_LOG', 'SEQ_TRANSACTION', 'SEQ_RESULT',
          'SEQ_EVALUATION', 'SEQ_RULE', 'SEQ_REVIEW', 'SEQ_REQUEST',
          'SEQ_BUDGET', 'SEQ_CATEGORY', 'SEQ_EMPLOYEE', 'SEQ_DEPARTMENT')))
ORDER BY object_type, object_name;

PROMPT Confirming removes the project tables and the data in them.
ACCEPT project_cleanup_confirm NUMBER FORMAT '9' DEFAULT '0' PROMPT 'Enter 1 to clean up this schema, or press Enter to cancel: '

DECLARE
    v_removed PLS_INTEGER := 0;
    v_hod_constraint NUMBER;
    PROCEDURE drop_if_present(p_type VARCHAR2, p_name VARCHAR2) IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_count
        FROM user_objects
        WHERE object_type = p_type AND object_name = p_name
          AND oracle_maintained = 'N';
        IF v_count > 0 THEN
            DBMS_OUTPUT.PUT_LINE('Dropping ' || p_type || ' ' || p_name);
            EXECUTE IMMEDIATE 'DROP ' || p_type || ' ' || p_name;
            v_removed := v_removed + 1;
        END IF;
    END;
BEGIN
    IF &project_cleanup_confirm <> 1 THEN
        DBMS_OUTPUT.PUT_LINE('Cleanup cancelled.');
        RETURN;
    END IF;
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') = 'SYS'
       OR SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') <> SYS_CONTEXT('USERENV', 'SESSION_USER') THEN
        RAISE_APPLICATION_ERROR(-20193, 'Connect directly to the schema that owns the project objects. Cleanup is disabled for SYS.');
    END IF;
    drop_if_present('SYNONYM', 'REQ_DETAILS');
    drop_if_present('VIEW', 'REQUEST_DETAILS_VIEW');
    drop_if_present('INDEX', 'IDX_REQUEST_EMPLOYEE');
    drop_if_present('PACKAGE BODY', 'RESOURCE_REQUEST_PKG');
    drop_if_present('PACKAGE', 'RESOURCE_REQUEST_PKG');
    drop_if_present('TRIGGER', 'TRG_REQUEST_STATUS');
    drop_if_present('PROCEDURE', 'PENDING_REQUEST_REPORT');
    drop_if_present('PROCEDURE', 'EVALUATE_REQUEST');
    drop_if_present('PROCEDURE', 'REVIEW_REQUEST');
    drop_if_present('PROCEDURE', 'SUBMIT_REQUEST');
    drop_if_present('FUNCTION', 'CALCULATE_SCORE');
    drop_if_present('FUNCTION', 'GET_AVAILABLE_BUDGET');
    -- Drop child tables before their referenced tables.
    drop_if_present('TABLE', 'ESCALATION');
    drop_if_present('TABLE', 'DECISION_LOG');
    drop_if_present('TABLE', 'BUDGET_TRANSACTION');
    drop_if_present('TABLE', 'RULE_RESULT');
    drop_if_present('TABLE', 'EVALUATION');
    drop_if_present('TABLE', 'EVALUATION_RULE');
    drop_if_present('TABLE', 'HOD_REVIEW');
    drop_if_present('TABLE', 'RESOURCE_REQUEST');
    drop_if_present('TABLE', 'ANNUAL_BUDGET');
    drop_if_present('TABLE', 'RESOURCE_CATEGORY');
    -- Break the department/employee foreign-key cycle, if the link still exists.
    SELECT COUNT(*) INTO v_hod_constraint
    FROM user_constraints c
    JOIN user_objects o ON o.object_name = c.table_name AND o.object_type = 'TABLE'
    WHERE c.table_name = 'DEPARTMENT' AND c.constraint_name = 'FK_DEPT_HOD'
      AND c.constraint_type = 'R' AND o.oracle_maintained = 'N';
    IF v_hod_constraint = 1 THEN
        EXECUTE IMMEDIATE 'ALTER TABLE DEPARTMENT DROP CONSTRAINT FK_DEPT_HOD';
    END IF;
    drop_if_present('TABLE', 'EMPLOYEE');
    drop_if_present('TABLE', 'DEPARTMENT');
    -- Remove old sequence counters so the seed IDs start correctly next time.
    drop_if_present('SEQUENCE', 'SEQ_ESCALATION');
    drop_if_present('SEQUENCE', 'SEQ_LOG');
    drop_if_present('SEQUENCE', 'SEQ_TRANSACTION');
    drop_if_present('SEQUENCE', 'SEQ_RESULT');
    drop_if_present('SEQUENCE', 'SEQ_EVALUATION');
    drop_if_present('SEQUENCE', 'SEQ_RULE');
    drop_if_present('SEQUENCE', 'SEQ_REVIEW');
    drop_if_present('SEQUENCE', 'SEQ_REQUEST');
    drop_if_present('SEQUENCE', 'SEQ_BUDGET');
    drop_if_present('SEQUENCE', 'SEQ_CATEGORY');
    drop_if_present('SEQUENCE', 'SEQ_EMPLOYEE');
    drop_if_present('SEQUENCE', 'SEQ_DEPARTMENT');
    DBMS_OUTPUT.PUT_LINE('Cleanup complete. Project objects dropped: ' || v_removed);
END;
/

UNDEFINE project_cleanup_confirm
