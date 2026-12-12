PROMPT ========================================
PROMPT IT RESOURCE ALLOCATION - VERIFY DATABASE
PROMPT ========================================

WHENEVER SQLERROR CONTINUE NONE
SET SERVEROUTPUT ON SIZE UNLIMITED
SET SQLBLANKLINES OFF

DECLARE
    v_objects NUMBER := 0;
    v_valid NUMBER := 0;
    v_count NUMBER;
    v_weight NUMBER;
    v_budget_id NUMBER;
    v_discretionary NUMBER;
    v_committed NUMBER;
    v_available NUMBER;
    PROCEDURE expect(p_label VARCHAR2, p_actual NUMBER, p_expected NUMBER) IS
    BEGIN
        IF p_actual IS NULL OR p_actual <> p_expected THEN
            RAISE_APPLICATION_ERROR(-20194, p_label || ' expected ' || p_expected
                || ', found ' || NVL(TO_CHAR(p_actual), 'NULL') || '.');
        END IF;
        DBMS_OUTPUT.PUT_LINE(p_label || ' = ' || p_actual);
    END;
BEGIN
    FOR installed IN (
        SELECT object_type, COUNT(*) AS object_count,
               COUNT(CASE WHEN status = 'VALID' THEN 1 END) AS valid_count
        FROM user_objects
        WHERE oracle_maintained = 'N'
          AND ((object_type = 'TABLE' AND object_name IN (
                  'DEPARTMENT', 'EMPLOYEE', 'RESOURCE_CATEGORY', 'ANNUAL_BUDGET',
                  'RESOURCE_REQUEST', 'HOD_REVIEW', 'EVALUATION_RULE', 'EVALUATION',
                  'RULE_RESULT', 'BUDGET_TRANSACTION', 'DECISION_LOG', 'ESCALATION'))
               OR (object_type = 'SEQUENCE' AND object_name IN (
                  'SEQ_DEPARTMENT', 'SEQ_EMPLOYEE', 'SEQ_CATEGORY', 'SEQ_BUDGET',
                  'SEQ_REQUEST', 'SEQ_REVIEW', 'SEQ_RULE', 'SEQ_EVALUATION',
                  'SEQ_RESULT', 'SEQ_TRANSACTION', 'SEQ_LOG', 'SEQ_ESCALATION'))
               OR (object_type = 'FUNCTION' AND object_name IN ('GET_AVAILABLE_BUDGET', 'CALCULATE_SCORE'))
               OR (object_type = 'PROCEDURE' AND object_name IN ('SUBMIT_REQUEST', 'REVIEW_REQUEST', 'EVALUATE_REQUEST', 'PENDING_REQUEST_REPORT'))
               OR (object_type = 'TRIGGER' AND object_name = 'TRG_REQUEST_STATUS')
               OR (object_type IN ('PACKAGE', 'PACKAGE BODY') AND object_name = 'RESOURCE_REQUEST_PKG')
               OR (object_type = 'VIEW' AND object_name = 'REQUEST_DETAILS_VIEW')
               OR (object_type = 'INDEX' AND object_name = 'IDX_REQUEST_EMPLOYEE')
               OR (object_type = 'SYNONYM' AND object_name = 'REQ_DETAILS'))
        GROUP BY object_type
        ORDER BY object_type
    ) LOOP
        DBMS_OUTPUT.PUT_LINE(RPAD(installed.object_type, 16) || installed.valid_count
            || ' of ' || installed.object_count || ' valid');
        v_objects := v_objects + installed.object_count;
        v_valid := v_valid + installed.valid_count;
    END LOOP;
    expect('Valid project objects', v_valid, 36);
    expect('Installed project objects', v_objects, 36);
    SELECT COUNT(*) INTO v_count
    FROM user_errors
    WHERE attribute = 'ERROR'
      AND name IN ('GET_AVAILABLE_BUDGET', 'CALCULATE_SCORE', 'SUBMIT_REQUEST',
                   'REVIEW_REQUEST', 'EVALUATE_REQUEST', 'TRG_REQUEST_STATUS',
                   'RESOURCE_REQUEST_PKG', 'PENDING_REQUEST_REPORT', 'REQUEST_DETAILS_VIEW');
    expect('Project compile errors', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM user_triggers
    WHERE trigger_name = 'TRG_REQUEST_STATUS' AND status = 'ENABLED';
    expect('Enabled status trigger', v_count, 1);
    SELECT COUNT(*) INTO v_count FROM user_sequences
    WHERE increment_by = 1 AND cache_size = 0
      AND sequence_name IN (
          'SEQ_DEPARTMENT', 'SEQ_EMPLOYEE', 'SEQ_CATEGORY', 'SEQ_BUDGET',
          'SEQ_REQUEST', 'SEQ_REVIEW', 'SEQ_RULE', 'SEQ_EVALUATION',
          'SEQ_RESULT', 'SEQ_TRANSACTION', 'SEQ_LOG', 'SEQ_ESCALATION');
    expect('Project sequences with expected settings', v_count, 12);
    SELECT COUNT(*) INTO v_count FROM department;
    expect('Sample departments', v_count, 5);
    SELECT COUNT(*) INTO v_count FROM employee;
    expect('Sample employees', v_count, 11);
    SELECT COUNT(*) INTO v_count FROM department WHERE hod_employee_id IS NOT NULL;
    expect('Assigned HODs', v_count, 5);
    SELECT COUNT(*) INTO v_count FROM resource_category;
    expect('Sample resource categories', v_count, 6);
    SELECT COUNT(*) INTO v_count FROM annual_budget;
    expect('Sample annual budgets', v_count, 1);
    SELECT COUNT(*) INTO v_count FROM evaluation_rule;
    expect('Sample evaluation rules', v_count, 5);
    SELECT COUNT(*), SUM(weight) INTO v_count, v_weight
    FROM evaluation_rule WHERE is_active = 'Y';
    expect('Active evaluation rules', v_count, 5);
    expect('Active evaluation weight', v_weight, 100);
    SELECT b.budget_id, b.allocated_amount - b.earmarked_amount, NVL(SUM(t.committed_amount), 0)
    INTO v_budget_id, v_discretionary, v_committed
    FROM annual_budget b
    LEFT JOIN budget_transaction t ON t.budget_id = b.budget_id
    WHERE b.financial_year = 2026
    GROUP BY b.budget_id, b.allocated_amount, b.earmarked_amount;
    expect('Sample discretionary allocation', v_discretionary, 6000000);
    v_available := resource_request_pkg.available_budget(v_budget_id);
    expect('Available budget (INR)', v_available, v_discretionary - v_committed);
    IF v_available < 0 THEN
        RAISE_APPLICATION_ERROR(-20194, 'The available budget is negative.');
    END IF;
    SELECT COUNT(*) INTO v_count FROM evaluation e
    WHERE e.total_score <> resource_request_pkg.score(e.evaluation_id);
    expect('Stored scores with mismatched calculations', v_count, 0);
    DBMS_OUTPUT.PUT_LINE('Verification passed.');
END;
/
