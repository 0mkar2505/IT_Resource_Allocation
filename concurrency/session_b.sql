PROMPT ========================================
PROMPT CONCURRENCY SESSION B - WAIT AND RECHECK BUDGET
PROMPT ========================================

WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET SERVEROUTPUT ON SIZE UNLIMITED
SET AUTOCOMMIT OFF
SET EXITCOMMIT OFF
SET DEFINE OFF
SET SQLBLANKLINES OFF

PROMPT Start while terminal A still holds the budget row lock.
PROMPT Expected after A commits: Fixture B escalates and INR 40000 remains.

DECLARE
    v_budget_id annual_budget.budget_id%TYPE;
    v_request_id resource_request.request_id%TYPE;
    v_status resource_request.request_status%TYPE;
    v_reason escalation.escalation_reason%TYPE;
    v_commitments NUMBER;
    v_total NUMBER;
    v_remaining NUMBER;
BEGIN
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') IN ('SYS', 'SYSTEM')
       OR SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') <> SYS_CONTEXT('USERENV', 'SESSION_USER') THEN
        RAISE_APPLICATION_ERROR(-20130, 'Connect directly to a dedicated application schema.');
    END IF;
    SELECT budget_id INTO v_budget_id FROM annual_budget WHERE financial_year = 2099;
    SELECT request_id INTO v_request_id FROM resource_request
    WHERE budget_id = v_budget_id AND resource_description = 'Concurrency Fixture B'
      AND request_status = 'EVALUATED';
    evaluate_request(v_request_id, 101);
    SELECT r.request_status, e.escalation_reason INTO v_status, v_reason
    FROM resource_request r JOIN escalation e ON e.request_id = r.request_id
    WHERE r.request_id = v_request_id;
    SELECT COUNT(*), NVL(SUM(committed_amount), 0) INTO v_commitments, v_total
    FROM budget_transaction WHERE budget_id = v_budget_id;
    v_remaining := get_available_budget(v_budget_id);
    IF v_status <> 'ESCALATED' OR v_reason <> 'Good score but insufficient budget.'
       OR v_commitments <> 1 OR v_total <> 60000 OR v_remaining <> 40000 THEN
        RAISE_APPLICATION_ERROR(-20132, 'Session B budget reconciliation failed. Run the sessions in the documented order.');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Actual: ' || v_status || ', ' || v_reason || ' Available: ' || v_remaining);
END;
/

COMMIT;
PROMPT Session B verified and committed the escalation.
