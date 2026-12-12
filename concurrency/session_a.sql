PROMPT ========================================
PROMPT CONCURRENCY SESSION A - APPROVE AND HOLD THE BUDGET ROW LOCK
PROMPT ========================================

WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET SERVEROUTPUT ON SIZE UNLIMITED
SET AUTOCOMMIT OFF
SET EXITCOMMIT OFF
SET DEFINE OFF
SET SQLBLANKLINES OFF

DECLARE
    v_budget_id annual_budget.budget_id%TYPE;
    v_request_id resource_request.request_id%TYPE;
    v_status resource_request.request_status%TYPE;
    v_commitment budget_transaction.committed_amount%TYPE;
BEGIN
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') IN ('SYS', 'SYSTEM')
       OR SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') <> SYS_CONTEXT('USERENV', 'SESSION_USER') THEN
        RAISE_APPLICATION_ERROR(-20130, 'Connect directly to a dedicated application schema.');
    END IF;
    SELECT budget_id INTO v_budget_id FROM annual_budget WHERE financial_year = 2099;
    SELECT request_id INTO v_request_id FROM resource_request
    WHERE budget_id = v_budget_id AND resource_description = 'Concurrency Fixture A'
      AND request_status = 'EVALUATED';
    IF get_available_budget(v_budget_id) <> 100000 THEN
        RAISE_APPLICATION_ERROR(-20131, 'Session A expected the unused INR 100000 test budget.');
    END IF;
    evaluate_request(v_request_id, 101);
    SELECT request_status INTO v_status FROM resource_request WHERE request_id = v_request_id;
    SELECT committed_amount INTO v_commitment FROM budget_transaction
    WHERE request_id = v_request_id AND budget_id = v_budget_id;
    IF v_status <> 'APPROVED' OR v_commitment <> 60000 OR get_available_budget(v_budget_id) <> 40000 THEN
        RAISE_APPLICATION_ERROR(-20131, 'Session A expected approval, an INR 60000 commitment and INR 40000 remaining.');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Actual: ' || v_status || ', commitment ' || v_commitment || ', available to A ' || get_available_budget(v_budget_id));
END;
/

PROMPT Leave this terminal open. Its transaction holds the year 2099 budget row lock.
PROMPT Run @concurrency/session_b.sql in terminal B and observe that it waits.
PROMPT Return here and enter COMMIT; to let terminal B proceed.
