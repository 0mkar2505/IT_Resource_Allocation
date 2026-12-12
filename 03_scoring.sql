PROMPT ========================================
PROMPT MODULE 03 - BUDGET AND WEIGHTED SCORING
PROMPT ========================================

CREATE OR REPLACE FUNCTION get_available_budget (
    p_budget_id NUMBER
)
RETURN NUMBER
IS
    v_allocated NUMBER;
    v_earmarked NUMBER;
    v_committed NUMBER;
BEGIN
    SELECT allocated_amount, earmarked_amount
    INTO v_allocated, v_earmarked
    FROM annual_budget
    WHERE budget_id = p_budget_id;
    SELECT NVL(SUM(committed_amount), 0)
    INTO v_committed
    FROM budget_transaction
    WHERE budget_id = p_budget_id;
    RETURN v_allocated - v_earmarked - v_committed;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20001, 'Budget not found.');
END;
/

SHOW ERRORS FUNCTION GET_AVAILABLE_BUDGET

CREATE OR REPLACE FUNCTION calculate_score (
    p_evaluation_id NUMBER
)
RETURN NUMBER
IS
    v_score NUMBER;
    v_count NUMBER;
    v_weight NUMBER;
BEGIN
    SELECT NVL(SUM(awarded_score), 0),
           COUNT(*),
           NVL(SUM(weight_applied), 0)
    INTO v_score, v_count, v_weight
    FROM rule_result
    WHERE evaluation_id = p_evaluation_id;
    IF v_count <> 5 OR v_weight <> 100 THEN
        RAISE_APPLICATION_ERROR(-20002,
            'Evaluation metrics are incomplete or invalid.');
    END IF;
    RETURN v_score;
END;
/

SHOW ERRORS FUNCTION CALCULATE_SCORE

SELECT object_name, object_type, status
FROM user_objects
WHERE (object_name = 'GET_AVAILABLE_BUDGET' AND object_type = 'FUNCTION') OR
      (object_name = 'CALCULATE_SCORE' AND object_type = 'FUNCTION')
ORDER BY object_type, object_name;

DECLARE
    v_valid NUMBER;
    v_errors NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_valid
    FROM user_objects
    WHERE status = 'VALID'
      AND ((object_name = 'GET_AVAILABLE_BUDGET' AND object_type = 'FUNCTION') OR
      (object_name = 'CALCULATE_SCORE' AND object_type = 'FUNCTION'));
    SELECT COUNT(*) INTO v_errors
    FROM user_errors
    WHERE attribute = 'ERROR'
      AND name IN ('GET_AVAILABLE_BUDGET', 'CALCULATE_SCORE');
    IF v_valid <> 2 OR v_errors <> 0 THEN
        RAISE_APPLICATION_ERROR(-20103, 'A required object is missing, invalid, or has compilation errors.');
    END IF;
END;
/

COLUMN available_budget FORMAT 999999990.00
SELECT financial_year, get_available_budget(budget_id) AS available_budget
FROM annual_budget
ORDER BY financial_year;
