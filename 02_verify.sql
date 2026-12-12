PROMPT ========================================
PROMPT MODULE 02 - VERIFY INITIAL INSTALLATION
PROMPT ========================================

COLUMN table_name FORMAT A25
COLUMN sequence_name FORMAT A25
COLUMN department_name FORMAT A25
COLUMN employee_name FORMAT A25
COLUMN hod_name FORMAT A25
COLUMN designation FORMAT A24
COLUMN email FORMAT A30
COLUMN category_name FORMAT A22
COLUMN description FORMAT A55
COLUMN rule_name FORMAT A30
COLUMN entity FORMAT A24

SELECT table_name
FROM user_tables
WHERE table_name IN (
      'DEPARTMENT', 'EMPLOYEE', 'RESOURCE_CATEGORY', 'ANNUAL_BUDGET',
      'RESOURCE_REQUEST', 'HOD_REVIEW', 'EVALUATION_RULE', 'EVALUATION',
      'RULE_RESULT', 'BUDGET_TRANSACTION', 'DECISION_LOG', 'ESCALATION'
)
ORDER BY table_name;

SELECT sequence_name, increment_by, cache_size
FROM user_sequences
WHERE sequence_name IN (
      'SEQ_DEPARTMENT', 'SEQ_EMPLOYEE', 'SEQ_CATEGORY', 'SEQ_BUDGET',
      'SEQ_REQUEST', 'SEQ_REVIEW', 'SEQ_RULE', 'SEQ_EVALUATION',
      'SEQ_RESULT', 'SEQ_TRANSACTION', 'SEQ_LOG', 'SEQ_ESCALATION'
)
ORDER BY sequence_name;

SELECT department_id, department_name, hod_employee_id
FROM department
ORDER BY department_id;

SELECT employee_id, department_id, employee_name, email, designation, is_senior, system_role
FROM employee
ORDER BY employee_id;

SELECT d.department_id, d.department_name, e.employee_id AS hod_employee_id, e.employee_name AS hod_name
FROM department d
LEFT JOIN employee e ON d.department_id = e.department_id AND d.hod_employee_id = e.employee_id
ORDER BY d.department_id;

SELECT category_id, category_name, description
FROM resource_category
ORDER BY category_id;

SELECT financial_year, allocated_amount, earmarked_amount,
       allocated_amount - earmarked_amount AS discretionary_budget
FROM annual_budget
ORDER BY financial_year;

SELECT rule_id, rule_name, weight, is_active
FROM evaluation_rule
ORDER BY rule_id;

SELECT SUM(weight) AS active_weight FROM evaluation_rule WHERE is_active = 'Y';

SELECT 'Departments' AS entity, COUNT(*) AS actual, 5 AS expected FROM department
UNION ALL SELECT 'Employees', COUNT(*), 11 FROM employee
UNION ALL SELECT 'Resource categories', COUNT(*), 6 FROM resource_category
UNION ALL SELECT 'Annual budgets', COUNT(*), 1 FROM annual_budget
UNION ALL SELECT 'Evaluation rules', COUNT(*), 5 FROM evaluation_rule
UNION ALL SELECT 'Resource requests', COUNT(*), 0 FROM resource_request
UNION ALL SELECT 'HOD reviews', COUNT(*), 0 FROM hod_review
UNION ALL SELECT 'Evaluations', COUNT(*), 0 FROM evaluation
UNION ALL SELECT 'Rule results', COUNT(*), 0 FROM rule_result
UNION ALL SELECT 'Budget transactions', COUNT(*), 0 FROM budget_transaction
UNION ALL SELECT 'Decision log records', COUNT(*), 0 FROM decision_log
UNION ALL SELECT 'Escalations', COUNT(*), 0 FROM escalation;

DECLARE
    v_count NUMBER;
    v_weight NUMBER;
    v_discretionary NUMBER;
    PROCEDURE expect(p_label VARCHAR2, p_actual NUMBER, p_expected NUMBER) IS
    BEGIN
        IF p_actual IS NULL OR p_actual <> p_expected THEN
            RAISE_APPLICATION_ERROR(-20102, p_label || ' expected ' || p_expected || ', found ' || NVL(TO_CHAR(p_actual), 'NULL'));
        END IF;
    END;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM user_tables
    WHERE table_name IN (
        'DEPARTMENT', 'EMPLOYEE', 'RESOURCE_CATEGORY', 'ANNUAL_BUDGET',
        'RESOURCE_REQUEST', 'HOD_REVIEW', 'EVALUATION_RULE', 'EVALUATION',
        'RULE_RESULT', 'BUDGET_TRANSACTION', 'DECISION_LOG', 'ESCALATION'
    );
    expect('Project tables', v_count, 12);
    SELECT COUNT(*) INTO v_count
    FROM user_sequences
    WHERE increment_by = 1 AND cache_size = 0
      AND sequence_name IN (
        'SEQ_DEPARTMENT', 'SEQ_EMPLOYEE', 'SEQ_CATEGORY', 'SEQ_BUDGET',
        'SEQ_REQUEST', 'SEQ_REVIEW', 'SEQ_RULE', 'SEQ_EVALUATION',
        'SEQ_RESULT', 'SEQ_TRANSACTION', 'SEQ_LOG', 'SEQ_ESCALATION'
    );
    expect('Project sequences', v_count, 12);
    SELECT COUNT(*) INTO v_count FROM department;
    expect('Departments', v_count, 5);
    SELECT COUNT(*) INTO v_count FROM employee;
    expect('Employees', v_count, 11);
    SELECT COUNT(*) INTO v_count FROM resource_category;
    expect('Resource categories', v_count, 6);
    SELECT COUNT(*) INTO v_count FROM annual_budget;
    expect('Annual budgets', v_count, 1);
    SELECT COUNT(*) INTO v_count FROM evaluation_rule;
    expect('Evaluation rules', v_count, 5);
    SELECT COUNT(*) INTO v_count FROM resource_request;
    expect('Resource requests', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM hod_review;
    expect('HOD reviews', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM evaluation;
    expect('Evaluations', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM rule_result;
    expect('Rule results', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM budget_transaction;
    expect('Budget transactions', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM decision_log;
    expect('Decision log records', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM escalation;
    expect('Escalations', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM department WHERE hod_employee_id IS NOT NULL;
    expect('Assigned HODs', v_count, 5);
    SELECT COUNT(*), SUM(weight) INTO v_count, v_weight
    FROM evaluation_rule WHERE is_active = 'Y';
    expect('Active rules', v_count, 5);
    expect('Active rule weight', v_weight, 100);
    SELECT allocated_amount - earmarked_amount INTO v_discretionary
    FROM annual_budget WHERE financial_year = 2026;
    expect('Initial discretionary budget', v_discretionary, 6000000);
    DBMS_OUTPUT.PUT_LINE('Initial setup checks passed.');
END;
/
