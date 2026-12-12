PROMPT ========================================
PROMPT MODULE 09 - SAVEPOINT, COMMIT AND BUDGET PROTECTION
PROMPT ========================================

DECLARE
    v_budget_id annual_budget.budget_id%TYPE;
    v_security resource_request.request_id%TYPE;
    v_security_evaluation evaluation.evaluation_id%TYPE;
    v_first resource_request.request_id%TYPE;
    v_second resource_request.request_id%TYPE;
    v_cost resource_request.estimated_cost%TYPE;
    v_count NUMBER;
    v_status resource_request.request_status%TYPE;
    v_reason resource_request.status_reason%TYPE;
    PROCEDURE verify_security(p_expected_status VARCHAR2, p_expected_budget NUMBER, p_expected_commitment NUMBER) IS
        v_actual_status resource_request.request_status%TYPE;
        v_actual_budget NUMBER;
        v_commitment NUMBER;
        v_evaluation evaluation.evaluation_id%TYPE;
    BEGIN
        SELECT request_status INTO v_actual_status FROM resource_request WHERE request_id = v_security;
        SELECT evaluation_id INTO v_evaluation FROM evaluation WHERE request_id = v_security;
        SELECT NVL(SUM(committed_amount), 0) INTO v_commitment FROM budget_transaction WHERE request_id = v_security;
        v_actual_budget := get_available_budget(v_budget_id);
        DBMS_OUTPUT.PUT_LINE('Security Software status actual / expected: ' || v_actual_status || ' / ' || p_expected_status);
        DBMS_OUTPUT.PUT_LINE('Security Software commitment actual / expected: ' || v_commitment || ' / ' || p_expected_commitment);
        DBMS_OUTPUT.PUT_LINE('Available budget actual / expected: ' || v_actual_budget || ' / ' || p_expected_budget);
        IF v_actual_status <> p_expected_status OR v_actual_budget <> p_expected_budget
           OR v_commitment <> p_expected_commitment OR v_evaluation <> v_security_evaluation THEN
            RAISE_APPLICATION_ERROR(-20109, 'Security Software transaction verification failed.');
        END IF;
    END;
BEGIN
    SELECT budget_id INTO v_budget_id FROM annual_budget WHERE financial_year = 2026;
    SELECT request_id INTO v_security FROM resource_request
    WHERE budget_id = v_budget_id AND resource_description = 'Security Software';
    SELECT evaluation_id INTO v_security_evaluation FROM evaluation WHERE request_id = v_security;
    verify_security('EVALUATED', 5750000, 0);
    DBMS_OUTPUT.PUT_LINE('A - SAVEPOINT, then temporarily finalize Security Software and ROLLBACK TO SAVEPOINT');
    SAVEPOINT before_approval;
    evaluate_request(v_security, 101);
    verify_security('APPROVED', 5600000, 150000);
    ROLLBACK TO before_approval;
    verify_security('EVALUATED', 5750000, 0);
    DBMS_OUTPUT.PUT_LINE('B - Finalize Security Software again and COMMIT');
    evaluate_request(v_security, 101);
    verify_security('APPROVED', 5600000, 150000);
    COMMIT;
    verify_security('APPROVED', 5600000, 150000);
    DBMS_OUTPUT.PUT_LINE('C - Sequential budget protection. Expected: A approved, B escalated, INR 2240000 remains.');
    SAVEPOINT overspending_test;
    v_cost := ROUND(get_available_budget(v_budget_id) * 0.60, 2);
    submit_request(103, 1, v_budget_id, 'Server Infrastructure A', 1, v_cost, 'Infrastructure expansion', 'Improved performance', 'HIGH');
    v_first := seq_request.CURRVAL;
    submit_request(103, 1, v_budget_id, 'Server Infrastructure B', 1, v_cost, 'Infrastructure expansion', 'Improved performance', 'HIGH');
    v_second := seq_request.CURRVAL;
    evaluate_request(v_first, 101, 5, 5, 5, 5, 5);
    evaluate_request(v_second, 101, 5, 5, 5, 5, 5);
    SELECT request_status INTO v_status FROM resource_request WHERE request_id = v_first;
    IF v_status <> 'APPROVED' THEN
        RAISE_APPLICATION_ERROR(-20109, 'The first temporary request should have been approved.');
    END IF;
    SELECT request_status, status_reason INTO v_status, v_reason FROM resource_request WHERE request_id = v_second;
    IF v_status <> 'ESCALATED' OR v_reason IS NULL OR v_reason <> 'Good score but insufficient budget.'
       OR get_available_budget(v_budget_id) <> 2240000 THEN
        RAISE_APPLICATION_ERROR(-20109, 'The second temporary request should have escalated for insufficient funds.');
    END IF;
    SELECT COUNT(*) INTO v_count FROM budget_transaction WHERE request_id = v_first AND budget_id = v_budget_id AND committed_amount = v_cost;
    IF v_count <> 1 THEN
        RAISE_APPLICATION_ERROR(-20109, 'The first temporary request should have the expected commitment.');
    END IF;
    SELECT COUNT(*) INTO v_count FROM budget_transaction WHERE request_id = v_second;
    IF v_count <> 0 THEN
        RAISE_APPLICATION_ERROR(-20109, 'The escalated request should have no commitment.');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Temporary available budget actual / expected: ' || get_available_budget(v_budget_id) || ' / 2240000');
    ROLLBACK TO overspending_test;
    SELECT COUNT(*) INTO v_count FROM resource_request WHERE request_id IN (v_first, v_second);
    IF v_count <> 0 THEN
        RAISE_APPLICATION_ERROR(-20109, 'Temporary sequential test requests remain after rollback.');
    END IF;
    verify_security('APPROVED', 5600000, 150000);
    COMMIT;
END;
/
