PROMPT ========================================
PROMPT MODULE 08 - REQUEST WORKFLOW AND PRIORITY
PROMPT ========================================

DECLARE
    v_budget_id annual_budget.budget_id%TYPE;
    v_request_id resource_request.request_id%TYPE;
BEGIN
    SELECT budget_id INTO v_budget_id FROM annual_budget WHERE financial_year = 2026;
    DBMS_OUTPUT.PUT_LINE('Five computers - submit, review, and finalize');
    submit_request(104, 1, v_budget_id, 'Five computers', 5, 250000, 'Department expansion', 'Improved productivity', 'HIGH');
    v_request_id := seq_request.CURRVAL;
    review_request(v_request_id, 103, 'APPROVED', 'Required for departmental expansion');
    evaluate_request(v_request_id, 101, 5, 4, 5, 3, 4);
    DBMS_OUTPUT.PUT_LINE('Security Software - submit, review, and score only');
    submit_request(110, 4, v_budget_id, 'Security Software', 1, 150000, 'Data protection', 'Improved security', 'CRITICAL');
    v_request_id := seq_request.CURRVAL;
    review_request(v_request_id, 109, 'APPROVED', 'Required for data security');
    evaluate_request(v_request_id, 101, 5, 5, 4, 5, 4, 'N');
END;
/

PROMPT Request summary
COLUMN resource_description FORMAT A35
COLUMN request_status FORMAT A19
SELECT request_id, resource_description, total_score, request_status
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

PROMPT Request awaiting final processing
EXEC pending_request_report

COMMIT;
