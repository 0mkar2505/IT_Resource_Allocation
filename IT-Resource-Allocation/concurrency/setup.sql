PROMPT ========================================
PROMPT CONCURRENCY SETUP - ISOLATED YEAR 2099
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
    v_first resource_request.request_id%TYPE;
    v_second resource_request.request_id%TYPE;
    v_count NUMBER;
BEGIN
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') IN ('SYS', 'SYSTEM')
       OR SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') <> SYS_CONTEXT('USERENV', 'SESSION_USER') THEN
        RAISE_APPLICATION_ERROR(-20130, 'Connect directly to a dedicated application schema.');
    END IF;
    SELECT COUNT(*) INTO v_count FROM annual_budget WHERE financial_year = 2099;
    IF v_count <> 0 THEN
        RAISE_APPLICATION_ERROR(-20130, 'Test year 2099 is already in use. Use a fresh test schema.');
    END IF;
    v_budget_id := seq_budget.NEXTVAL;
    INSERT INTO annual_budget (budget_id, financial_year, allocated_amount, earmarked_amount, entered_by_employee_id)
    VALUES (v_budget_id, 2099, 100000, 0, 101);
    submit_request(103, 1, v_budget_id, 'Concurrency Fixture A', 1, 60000,
        'Concurrent approval fixture', 'Budget row lock demonstration', 'HIGH');
    v_first := seq_request.CURRVAL;
    submit_request(103, 1, v_budget_id, 'Concurrency Fixture B', 1, 60000,
        'Concurrent approval fixture', 'Budget row lock demonstration', 'HIGH');
    v_second := seq_request.CURRVAL;
    evaluate_request(v_first, 101, 5, 5, 5, 5, 5, 'N');
    evaluate_request(v_second, 101, 5, 5, 5, 5, 5, 'N');
    SELECT COUNT(*) INTO v_count
    FROM resource_request r JOIN evaluation e ON e.request_id = r.request_id
    WHERE r.request_id IN (v_first, v_second) AND r.request_status = 'EVALUATED'
      AND r.budget_id = v_budget_id AND r.estimated_cost = 60000 AND e.total_score = 100;
    IF v_count <> 2 OR get_available_budget(v_budget_id) <> 100000 THEN
        RAISE_APPLICATION_ERROR(-20130, 'The test fixture did not reach its expected evaluated state.');
    END IF;
END;
/

COMMIT;
PROMPT Fixture committed. In terminal A, run @concurrency/session_a.sql.
