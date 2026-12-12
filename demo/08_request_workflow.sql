PROMPT ========================================
PROMPT MODULE 08 - REQUEST WORKFLOW AND PRIORITY
PROMPT ========================================

PROMPT Expected: Five computers approved at 85, with INR 250000 committed.
PROMPT Expected: Security Software 93, Office Laptops 80, Network Switches 72 await final processing.

DECLARE
    v_budget_id annual_budget.budget_id%TYPE;
    v_computers resource_request.request_id%TYPE;
    v_security resource_request.request_id%TYPE;
    v_laptops resource_request.request_id%TYPE;
    v_switches resource_request.request_id%TYPE;
    v_evaluation evaluation.evaluation_id%TYPE;
    v_commitments NUMBER;
    v_committed NUMBER;
    v_rank VARCHAR2(400);
    v_available NUMBER;
    PROCEDURE verify_request(p_id NUMBER, p_status VARCHAR2, p_score NUMBER) IS
        v_status resource_request.request_status%TYPE;
        v_score evaluation.total_score%TYPE;
    BEGIN
        SELECT r.request_status, e.total_score INTO v_status, v_score
        FROM resource_request r JOIN evaluation e ON e.request_id = r.request_id
        WHERE r.request_id = p_id;
        IF v_status <> p_status OR v_score <> p_score THEN
            RAISE_APPLICATION_ERROR(-20108, 'Unexpected state or score for request ' || p_id);
        END IF;
    END;
BEGIN
    SELECT budget_id INTO v_budget_id FROM annual_budget WHERE financial_year = 2026;
    DBMS_OUTPUT.PUT_LINE('Five computers - submit, review, and finalize');
    submit_request(104, 1, v_budget_id, 'Five computers', 5, 250000, 'Department expansion', 'Improved productivity', 'HIGH');
    v_computers := seq_request.CURRVAL;
    review_request(v_computers, 103, 'APPROVED', 'Required for departmental expansion');
    evaluate_request(v_computers, 101, 5, 4, 5, 3, 4);
    verify_request(v_computers, 'APPROVED', 85);
    DBMS_OUTPUT.PUT_LINE('Security Software - submit, review, and score only');
    submit_request(110, 4, v_budget_id, 'Security Software', 1, 150000, 'Data protection', 'Improved security', 'CRITICAL');
    v_security := seq_request.CURRVAL;
    review_request(v_security, 109, 'APPROVED', 'Required for data security');
    evaluate_request(v_security, 101, 5, 5, 4, 5, 4, 'N');
    verify_request(v_security, 'EVALUATED', 93);
    DBMS_OUTPUT.PUT_LINE('Office Laptops - submit, review, and score only');
    submit_request(104, 1, v_budget_id, 'Office Laptops', 4, 200000, 'Replace old laptops', 'Better productivity', 'HIGH');
    v_laptops := seq_request.CURRVAL;
    review_request(v_laptops, 103, 'APPROVED', 'Replacement required');
    evaluate_request(v_laptops, 101, 4, 4, 5, 3, 4, 'N');
    verify_request(v_laptops, 'EVALUATED', 80);
    DBMS_OUTPUT.PUT_LINE('Network Switches - submit, review, and score only');
    submit_request(108, 3, v_budget_id, 'Network Switches', 3, 90000, 'Network upgrade', 'Improved connectivity', 'MEDIUM');
    v_switches := seq_request.CURRVAL;
    review_request(v_switches, 107, 'APPROVED', 'Network improvement required');
    evaluate_request(v_switches, 101, 4, 3, 4, 3, 4, 'N');
    verify_request(v_switches, 'EVALUATED', 72);
    SELECT COUNT(*), NVL(SUM(committed_amount), 0) INTO v_commitments, v_committed
    FROM budget_transaction WHERE budget_id = v_budget_id;
    v_available := resource_request_pkg.available_budget(v_budget_id);
    SELECT evaluation_id INTO v_evaluation FROM evaluation WHERE request_id = v_computers;
    IF v_commitments <> 1 OR v_committed <> 250000 OR v_available <> 5750000
       OR resource_request_pkg.score(v_evaluation) <> 85 THEN
        RAISE_APPLICATION_ERROR(-20108, 'Workflow commitment, budget or package score failed verification.');
    END IF;
    SELECT LISTAGG(resource_description || ' ' || total_score, ', ')
           WITHIN GROUP (ORDER BY total_score DESC, submitted_at, request_id) INTO v_rank
    FROM request_details_view WHERE request_status = 'EVALUATED';
    IF v_rank IS NULL OR v_rank <> 'Security Software 93, Office Laptops 80, Network Switches 72' THEN
        RAISE_APPLICATION_ERROR(-20108, 'Unexpected pending ranking.');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Actual / expected available budget: ' || v_available || ' / 5750000');
    DBMS_OUTPUT.PUT_LINE('Actual package score for Five computers: ' || resource_request_pkg.score(v_evaluation));
END;
/

PROMPT Cursor ranking for evaluated requests
SET ECHO ON
EXEC pending_request_report
SET ECHO OFF

COLUMN resource_description FORMAT A35
COLUMN employee_name FORMAT A25
COLUMN request_status FORMAT A19
SELECT request_id, resource_description, employee_name, total_score, request_status
FROM request_details_view ORDER BY request_id;

PROMPT The req_details synonym queries the same view.
SELECT request_id, resource_description, total_score, request_status
FROM req_details ORDER BY request_id;

SELECT request_id, committed_amount FROM budget_transaction ORDER BY request_id;
COMMIT;
