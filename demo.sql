PROMPT ========================================
PROMPT REQUEST WORKFLOW - THREE FINAL DECISIONS
PROMPT ========================================

SET SERVEROUTPUT ON SIZE UNLIMITED

DECLARE
    v_budget_id annual_budget.budget_id%TYPE;
    v_request_id resource_request.request_id%TYPE;
    v_escalation_cost resource_request.estimated_cost%TYPE;
BEGIN
    SELECT budget_id INTO v_budget_id FROM annual_budget WHERE financial_year = 2026;
    DBMS_OUTPUT.PUT_LINE('1. Five computers - HOD review and automatic approval');
    submit_request(104, 1, v_budget_id, 'Five computers', 5, 250000, 'Department expansion', 'Improved productivity', 'HIGH');
    v_request_id := seq_request.CURRVAL;
    review_request(v_request_id, 103, 'APPROVED', 'Required for departmental expansion');
    evaluate_request(v_request_id, 101, 5, 4, 5, 3, 4);
    DBMS_OUTPUT.PUT_LINE('2. Enterprise Data Centre - escalation to the VP');
    v_escalation_cost := get_available_budget(v_budget_id) + 100000;
    submit_request(103, 5, v_budget_id, 'Enterprise Data Centre', 1, v_escalation_cost, 'Storage expansion', 'Improved data management', 'HIGH');
    v_request_id := seq_request.CURRVAL;
    evaluate_request(v_request_id, 101, 5, 5, 5, 5, 5);
    DBMS_OUTPUT.PUT_LINE('3. Premium Monitor - rejection below the scoring threshold');
    submit_request(103, 1, v_budget_id, 'Premium Monitor', 1, 35000, 'Optional upgrade', 'Better display', 'LOW');
    v_request_id := seq_request.CURRVAL;
    evaluate_request(v_request_id, 101, 4, 4, 3, 3, 3);
END;
/

PROMPT Final decisions
COLUMN resource_description FORMAT A28
COLUMN request_status FORMAT A14
COLUMN status_reason FORMAT A45 WORD_WRAPPED
SELECT request_id, resource_description, total_score, request_status, status_reason
FROM req_details ORDER BY request_id;

PROMPT Budget summary in INR
COLUMN committed_amount HEADING 'Committed' FORMAT 999999990
COLUMN available_budget HEADING 'Available' FORMAT 999999990
SELECT NVL(SUM(t.committed_amount), 0) AS committed_amount,
       resource_request_pkg.available_budget(b.budget_id) AS available_budget
FROM annual_budget b
LEFT JOIN budget_transaction t ON t.budget_id = b.budget_id
WHERE b.financial_year = 2026
GROUP BY b.budget_id;

COMMIT;
