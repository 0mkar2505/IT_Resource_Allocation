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
    DBMS_OUTPUT.PUT_LINE('Office Laptops - submit, review, and score only');
    submit_request(104, 1, v_budget_id, 'Office Laptops', 4, 200000, 'Replace old laptops', 'Better productivity', 'HIGH');
    v_request_id := seq_request.CURRVAL;
    review_request(v_request_id, 103, 'APPROVED', 'Replacement required');
    evaluate_request(v_request_id, 101, 4, 4, 5, 3, 4, 'N');
    DBMS_OUTPUT.PUT_LINE('Network Switches - submit, review, and score only');
    submit_request(108, 3, v_budget_id, 'Network Switches', 3, 90000, 'Network upgrade', 'Improved connectivity', 'MEDIUM');
    v_request_id := seq_request.CURRVAL;
    review_request(v_request_id, 107, 'APPROVED', 'Network improvement required');
    evaluate_request(v_request_id, 101, 4, 3, 4, 3, 4, 'N');
END;
/

PROMPT Cursor ranking for evaluated requests
EXEC pending_request_report

COLUMN resource_description FORMAT A35
COLUMN employee_name FORMAT A25
COLUMN request_status FORMAT A19
SELECT request_id, resource_description, employee_name, total_score, request_status
FROM request_details_view ORDER BY request_id;

PROMPT The req_details synonym queries the same view.
SELECT request_id, resource_description, total_score, request_status
FROM req_details ORDER BY request_id;

SELECT request_id, committed_amount FROM budget_transaction ORDER BY request_id;
SELECT resource_request_pkg.score(e.evaluation_id) AS computer_score
FROM evaluation e
JOIN resource_request r ON r.request_id = e.request_id
WHERE r.resource_description = 'Five computers';

SELECT resource_request_pkg.available_budget(budget_id) AS available_budget
FROM annual_budget WHERE financial_year = 2026;

COMMIT;
