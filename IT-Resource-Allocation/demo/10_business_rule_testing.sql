PROMPT ========================================
PROMPT MODULE 10 - DECISION RULES AND NEGATIVE TESTS
PROMPT ========================================

DECLARE
    v_budget_id annual_budget.budget_id%TYPE;
    v_request_id resource_request.request_id%TYPE;
    v_approved_id resource_request.request_id%TYPE;
    v_status resource_request.request_status%TYPE;
    v_available NUMBER;
    v_cost NUMBER;
    v_count NUMBER;
    v_rule_count NUMBER;
    PROCEDURE check_request(p_status VARCHAR2, p_score NUMBER, p_reason VARCHAR2) IS
        v_description resource_request.resource_description%TYPE;
        v_actual_status resource_request.request_status%TYPE;
        v_reason resource_request.status_reason%TYPE;
        v_score evaluation.total_score%TYPE;
    BEGIN
        SELECT r.resource_description, r.request_status, e.total_score, r.status_reason
        INTO v_description, v_actual_status, v_score, v_reason
        FROM resource_request r LEFT JOIN evaluation e ON e.request_id = r.request_id
        WHERE r.request_id = v_request_id;
        DBMS_OUTPUT.PUT_LINE(v_description || ' status actual / expected: ' || v_actual_status || ' / ' || p_status
            || '; score: ' || NVL(TO_CHAR(v_score), 'none') || ' / ' || NVL(TO_CHAR(p_score), 'none'));
        IF v_actual_status <> p_status OR NVL(v_score, -1) <> NVL(p_score, -1)
           OR v_reason IS NULL OR v_reason <> p_reason THEN
            RAISE_APPLICATION_ERROR(-20110, 'Unexpected test outcome for ' || v_description);
        END IF;
    END;
    PROCEDURE check_decision_context(p_senior CHAR, p_sufficient CHAR) IS
        v_seniority decision_log.seniority_at_decision%TYPE;
        v_budget decision_log.budget_at_decision%TYPE;
        v_estimate resource_request.estimated_cost%TYPE;
    BEGIN
        SELECT l.seniority_at_decision, l.budget_at_decision, r.estimated_cost
        INTO v_seniority, v_budget, v_estimate
        FROM decision_log l JOIN resource_request r ON r.request_id = l.request_id
        WHERE l.request_id = v_request_id AND l.decision_stage = 'FINAL_DECISION';
        IF v_seniority IS NULL OR v_seniority <> p_senior OR v_budget IS NULL OR v_budget <> v_available
           OR (p_sufficient = 'Y' AND v_budget < v_estimate)
           OR (p_sufficient = 'N' AND v_budget >= v_estimate)
           OR get_available_budget(v_budget_id) <> v_available THEN
            RAISE_APPLICATION_ERROR(-20110, 'Unexpected decision context or budget for request ' || v_request_id);
        END IF;
    END;
BEGIN
    SELECT budget_id INTO v_budget_id FROM annual_budget WHERE financial_year = 2026;
    v_available := get_available_budget(v_budget_id);
    IF v_available <> 5600000 THEN
        RAISE_APPLICATION_ERROR(-20110, 'Expected the committed state from module 09.');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Additional Monitor - HOD rejection before evaluation');
    submit_request(104, 1, v_budget_id, 'Additional Monitor', 1, 15000, 'Extra display', 'Convenience', 'LOW');
    v_request_id := seq_request.CURRVAL;
    review_request(v_request_id, 103, 'REJECTED', 'Existing equipment is sufficient');
    check_request('REJECTED', NULL, 'Existing equipment is sufficient');
    DBMS_OUTPUT.PUT_LINE('Premium Monitor - HOD bypass, score 69, non-senior and sufficient funds');
    submit_request(103, 1, v_budget_id, 'Premium Monitor', 1, 35000, 'Optional upgrade', 'Better display', 'LOW');
    v_request_id := seq_request.CURRVAL;
    check_request('PENDING_EVALUATION', NULL, 'HOD review not required - HOD initiated request.');
    SELECT COUNT(*) INTO v_count FROM hod_review WHERE request_id = v_request_id;
    IF v_count <> 0 THEN
        RAISE_APPLICATION_ERROR(-20110, 'A HOD-initiated request has a review record.');
    END IF;
    evaluate_request(v_request_id, 101, 4, 4, 3, 3, 3);
    check_request('REJECTED', 69, 'Evaluation threshold not met.');
    check_decision_context('N', 'Y');
    DBMS_OUTPUT.PUT_LINE('Enterprise Data Centre - good score and insufficient funds');
    v_cost := get_available_budget(v_budget_id) + 100000;
    submit_request(103, 5, v_budget_id, 'Enterprise Data Centre', 1, v_cost, 'Storage expansion', 'Improved data management', 'HIGH');
    v_request_id := seq_request.CURRVAL;
    evaluate_request(v_request_id, 101, 5, 5, 5, 5, 5);
    check_request('ESCALATED', 100, 'Good score but insufficient budget.');
    check_decision_context('N', 'N');
    DBMS_OUTPUT.PUT_LINE('Premium Laptop - poor score, senior employee and sufficient funds');
    submit_request(107, 1, v_budget_id, 'Premium Laptop', 1, 100000, 'Optional upgrade', 'Improved convenience', 'LOW');
    v_request_id := seq_request.CURRVAL;
    evaluate_request(v_request_id, 101, 2, 2, 2, 2, 2);
    check_request('ESCALATED', 40, 'Poor score with seniority exception.');
    check_decision_context('Y', 'Y');
    DBMS_OUTPUT.PUT_LINE('Advanced Storage Infrastructure - poor score, senior employee and insufficient funds');
    v_cost := get_available_budget(v_budget_id) + 100000;
    submit_request(107, 5, v_budget_id, 'Advanced Storage Infrastructure', 1, v_cost, 'Optional expansion', 'Additional capacity', 'LOW');
    v_request_id := seq_request.CURRVAL;
    evaluate_request(v_request_id, 101, 2, 2, 2, 2, 2);
    check_request('ESCALATED', 40, 'Poor score with seniority exception.');
    check_decision_context('Y', 'N');
    DBMS_OUTPUT.PUT_LINE('Optional Storage Upgrade - poor score, non-senior and insufficient funds');
    v_cost := get_available_budget(v_budget_id) + 100000;
    submit_request(103, 5, v_budget_id, 'Optional Storage Upgrade', 1, v_cost, 'Optional upgrade', 'Additional storage', 'LOW');
    v_request_id := seq_request.CURRVAL;
    evaluate_request(v_request_id, 101, 2, 2, 2, 2, 2);
    check_request('REJECTED', 40, 'Evaluation threshold not met.');
    check_decision_context('N', 'N');
    DBMS_OUTPUT.PUT_LINE('Office Printer - rating 6 must raise ORA-20014 and leave no evaluation');
    submit_request(103, 1, v_budget_id, 'Office Printer', 1, 25000, 'Printing requirements', 'Improved efficiency', 'MEDIUM');
    v_request_id := seq_request.CURRVAL;
    SELECT COUNT(*) INTO v_rule_count FROM rule_result;
    BEGIN
        evaluate_request(v_request_id, 101, 6, 4, 4, 4, 4);
        RAISE_APPLICATION_ERROR(-20110, 'Rating 6 should have been rejected.');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE <> -20014 THEN
                RAISE;
            END IF;
            DBMS_OUTPUT.PUT_LINE('Expected error received: ' || SQLERRM);
    END;
    check_request('PENDING_EVALUATION', NULL, 'HOD review not required - HOD initiated request.');
    SELECT COUNT(*) INTO v_count FROM evaluation WHERE request_id = v_request_id;
    IF v_count <> 0 THEN
        RAISE_APPLICATION_ERROR(-20110, 'Invalid rating left an incomplete evaluation.');
    END IF;
    SELECT COUNT(*) INTO v_count FROM rule_result;
    IF v_count <> v_rule_count OR get_available_budget(v_budget_id) <> v_available THEN
        RAISE_APPLICATION_ERROR(-20110, 'Invalid rating left a rule result or changed the budget.');
    END IF;
    SELECT COUNT(*) INTO v_count FROM decision_log
    WHERE request_id = v_request_id AND decision_stage IN ('EVALUATION', 'FINAL_DECISION');
    IF v_count <> 0 THEN
        RAISE_APPLICATION_ERROR(-20110, 'Invalid rating left a decision record.');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Office Printer - retry with a score of exactly 70');
    evaluate_request(v_request_id, 101, 3, 4, 3, 3, 5);
    check_request('APPROVED', 70, 'Good score and sufficient budget.');
    DBMS_OUTPUT.PUT_LINE('Office Keyboard - score 71');
    submit_request(103, 1, v_budget_id, 'Office Keyboard', 1, 5000, 'Equipment replacement', 'Improved efficiency', 'MEDIUM');
    v_request_id := seq_request.CURRVAL;
    evaluate_request(v_request_id, 101, 3, 4, 4, 3, 4);
    check_request('APPROVED', 71, 'Good score and sufficient budget.');
    DBMS_OUTPUT.PUT_LINE('Five computers - changing APPROVED back to PENDING_HOD must raise ORA-20019');
    SELECT request_id INTO v_approved_id FROM resource_request
    WHERE budget_id = v_budget_id AND resource_description = 'Five computers' AND request_status = 'APPROVED';
    BEGIN
        UPDATE resource_request SET request_status = 'PENDING_HOD' WHERE request_id = v_approved_id;
        RAISE_APPLICATION_ERROR(-20110, 'The trigger should have rejected the invalid transition.');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE <> -20019 THEN
                RAISE;
            END IF;
            DBMS_OUTPUT.PUT_LINE('Expected error received: ' || SQLERRM);
    END;
    SELECT request_status INTO v_status FROM resource_request WHERE request_id = v_approved_id;
    IF v_status <> 'APPROVED' THEN
        RAISE_APPLICATION_ERROR(-20110, 'The failed transition modified the approved request.');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Five computers status actual / expected: ' || v_status || ' / APPROVED');
END;
/

COMMIT;
PROMPT Business rule cases verified and successful demonstration requests committed.
