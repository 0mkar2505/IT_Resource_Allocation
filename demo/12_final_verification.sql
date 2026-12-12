PROMPT ========================================
PROMPT MODULE 12 - FINAL VERIFICATION ACTUAL / EXPECTED
PROMPT ========================================

DECLARE
    v_count NUMBER;
    v_budget_id annual_budget.budget_id%TYPE;
    v_allocated annual_budget.allocated_amount%TYPE;
    v_earmarked annual_budget.earmarked_amount%TYPE;
    v_committed NUMBER;
    v_available NUMBER;
    PROCEDURE expect(p_label VARCHAR2, p_actual NUMBER, p_expected NUMBER) IS
        v_result VARCHAR2(100);
    BEGIN
        v_result := NVL(TO_CHAR(p_actual), 'NULL') || ' / ' || TO_CHAR(p_expected);
        DBMS_OUTPUT.PUT_LINE(RPAD(p_label, 47) || v_result);
        IF p_actual IS NULL OR p_actual <> p_expected THEN
            RAISE_APPLICATION_ERROR(-20120, p_label || ' actual / expected: ' || v_result);
        END IF;
    END;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM user_objects
    WHERE status = 'VALID'
      AND ((object_type = 'TABLE' AND object_name IN (
          'DEPARTMENT', 'EMPLOYEE', 'RESOURCE_CATEGORY', 'ANNUAL_BUDGET',
          'RESOURCE_REQUEST', 'HOD_REVIEW', 'EVALUATION_RULE', 'EVALUATION',
          'RULE_RESULT', 'BUDGET_TRANSACTION', 'DECISION_LOG', 'ESCALATION'))
       OR (object_type = 'SEQUENCE' AND object_name IN (
          'SEQ_DEPARTMENT', 'SEQ_EMPLOYEE', 'SEQ_CATEGORY', 'SEQ_BUDGET',
          'SEQ_REQUEST', 'SEQ_REVIEW', 'SEQ_RULE', 'SEQ_EVALUATION',
          'SEQ_RESULT', 'SEQ_TRANSACTION', 'SEQ_LOG', 'SEQ_ESCALATION'))
       OR (object_type = 'FUNCTION' AND object_name IN (
          'GET_AVAILABLE_BUDGET', 'CALCULATE_SCORE'))
       OR (object_type = 'PROCEDURE' AND object_name IN (
          'SUBMIT_REQUEST', 'REVIEW_REQUEST', 'EVALUATE_REQUEST', 'PENDING_REQUEST_REPORT'))
       OR (object_type = 'TRIGGER' AND object_name = 'TRG_REQUEST_STATUS')
       OR (object_type = 'PACKAGE' AND object_name = 'RESOURCE_REQUEST_PKG')
       OR (object_type = 'PACKAGE BODY' AND object_name = 'RESOURCE_REQUEST_PKG')
       OR (object_type = 'VIEW' AND object_name = 'REQUEST_DETAILS_VIEW')
       OR (object_type = 'INDEX' AND object_name = 'IDX_REQUEST_EMPLOYEE')
       OR (object_type = 'SYNONYM' AND object_name = 'REQ_DETAILS'));
    expect('Valid project objects', v_count, 36);
    SELECT COUNT(*) INTO v_count
    FROM user_errors
    WHERE attribute = 'ERROR'
      AND name IN ('GET_AVAILABLE_BUDGET', 'CALCULATE_SCORE', 'SUBMIT_REQUEST', 'REVIEW_REQUEST',
                   'EVALUATE_REQUEST', 'PENDING_REQUEST_REPORT', 'TRG_REQUEST_STATUS',
                   'RESOURCE_REQUEST_PKG', 'REQUEST_DETAILS_VIEW');
    expect('Project compilation errors', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM user_triggers
    WHERE trigger_name = 'TRG_REQUEST_STATUS' AND status = 'ENABLED';
    expect('Enabled status trigger', v_count, 1);
    SELECT COUNT(*) INTO v_count FROM annual_budget;
    expect('Annual budgets', v_count, 1);
    SELECT budget_id, allocated_amount, earmarked_amount INTO v_budget_id, v_allocated, v_earmarked
    FROM annual_budget WHERE financial_year = 2026;
    SELECT COUNT(*) INTO v_count FROM resource_request;
    expect('Total resource requests', v_count, 12);
    SELECT COUNT(*) INTO v_count FROM resource_request WHERE request_status = 'APPROVED';
    expect('Approved requests', v_count, 4);
    SELECT COUNT(*) INTO v_count FROM resource_request WHERE request_status = 'REJECTED';
    expect('Rejected requests', v_count, 3);
    SELECT COUNT(*) INTO v_count FROM resource_request WHERE request_status = 'ESCALATED';
    expect('Escalated requests', v_count, 3);
    SELECT COUNT(*) INTO v_count FROM resource_request WHERE request_status = 'EVALUATED';
    expect('Evaluated requests awaiting final processing', v_count, 2);
    -- Check the named fixtures independently of sequence gaps.
    WITH expected (resource_description, cost, score, expected_status) AS (
        SELECT 'Five computers', 250000, 85, 'APPROVED' FROM dual
        UNION ALL SELECT 'Security Software', 150000, 93, 'APPROVED' FROM dual
        UNION ALL SELECT 'Office Laptops', 200000, 80, 'EVALUATED' FROM dual
        UNION ALL SELECT 'Network Switches', 90000, 72, 'EVALUATED' FROM dual
        UNION ALL SELECT 'Additional Monitor', 15000, CAST(NULL AS NUMBER), 'REJECTED' FROM dual
        UNION ALL SELECT 'Premium Monitor', 35000, 69, 'REJECTED' FROM dual
        UNION ALL SELECT 'Enterprise Data Centre', 5700000, 100, 'ESCALATED' FROM dual
        UNION ALL SELECT 'Premium Laptop', 100000, 40, 'ESCALATED' FROM dual
        UNION ALL SELECT 'Advanced Storage Infrastructure', 5700000, 40, 'ESCALATED' FROM dual
        UNION ALL SELECT 'Optional Storage Upgrade', 5700000, 40, 'REJECTED' FROM dual
        UNION ALL SELECT 'Office Printer', 25000, 70, 'APPROVED' FROM dual
        UNION ALL SELECT 'Office Keyboard', 5000, 71, 'APPROVED' FROM dual
    )
    SELECT COUNT(*) INTO v_count
    FROM expected x
    JOIN resource_request r ON r.resource_description = x.resource_description
        AND r.budget_id = v_budget_id AND r.estimated_cost = x.cost AND r.request_status = x.expected_status
    LEFT JOIN evaluation e ON e.request_id = r.request_id
    WHERE NVL(e.total_score, -1) = NVL(x.score, -1);
    expect('Original requests matching cost, status, score', v_count, 12);
    SELECT COUNT(*) INTO v_count
    FROM (
        SELECT resource_description, total_score,
               ROW_NUMBER() OVER (ORDER BY total_score DESC, submitted_at, request_id) AS priority
        FROM request_details_view WHERE request_status = 'EVALUATED'
    )
    WHERE (priority = 1 AND resource_description = 'Office Laptops' AND total_score = 80)
       OR (priority = 2 AND resource_description = 'Network Switches' AND total_score = 72);
    expect('Expected ranked requests', v_count, 2);
    SELECT COUNT(*) INTO v_count
    FROM resource_request r
    LEFT JOIN budget_transaction t ON t.request_id = r.request_id
    WHERE (r.request_status = 'APPROVED'
           AND (t.request_id IS NULL OR t.budget_id <> r.budget_id OR t.committed_amount <> r.estimated_cost))
       OR (r.request_status <> 'APPROVED' AND t.request_id IS NOT NULL);
    expect('Improper or missing commitments', v_count, 0);
    SELECT COUNT(*), NVL(SUM(committed_amount), 0) INTO v_count, v_committed
    FROM budget_transaction WHERE budget_id = v_budget_id;
    expect('Budget commitment rows', v_count, 4);
    v_available := get_available_budget(v_budget_id);
    expect('Annual allocation (INR)', v_allocated, 9000000);
    expect('Earmarked amount (INR)', v_earmarked, 3000000);
    expect('Discretionary allocation (INR)', v_allocated - v_earmarked, 6000000);
    expect('Total committed funds (INR)', v_committed, 430000);
    expect('Remaining discretionary budget (INR)', v_available, 5570000);
    expect('Budget reconciliation difference (INR)', v_allocated - v_earmarked - v_committed - v_available, 0);
    SELECT COUNT(*) INTO v_count FROM annual_budget WHERE get_available_budget(budget_id) < 0;
    expect('Negative available balances', v_count, 0);
    SELECT COUNT(*) INTO v_count
    FROM resource_request r
    LEFT JOIN escalation e ON e.request_id = r.request_id
    WHERE (r.request_status = 'ESCALATED'
           AND (e.request_id IS NULL OR e.escalation_status <> 'REFERRED'
                OR r.status_reason IS NULL OR r.status_reason <> e.escalation_reason))
       OR (r.request_status <> 'ESCALATED' AND e.request_id IS NOT NULL);
    expect('Improper or missing escalation records', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM evaluation;
    expect('Stored evaluations', v_count, 11);
    SELECT COUNT(*) INTO v_count FROM rule_result;
    expect('Stored criterion results', v_count, 55);
    SELECT COUNT(*) INTO v_count
    FROM evaluation e
    LEFT JOIN (
        SELECT evaluation_id, COUNT(*) AS metric_count, SUM(weight_applied) AS total_weight,
               SUM(awarded_score) AS result_score
        FROM rule_result GROUP BY evaluation_id
    ) rr ON rr.evaluation_id = e.evaluation_id
    WHERE rr.evaluation_id IS NULL OR rr.metric_count <> 5 OR rr.total_weight <> 100
       OR rr.result_score <> e.total_score OR e.threshold_used <> 70;
    expect('Evaluations with inconsistent criteria', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM evaluation e WHERE calculate_score(e.evaluation_id) <> e.total_score;
    expect('Scores differing from scoring function', v_count, 0);
    -- Verify all required stages and that the audit chain reaches the stored status.
    SELECT COUNT(*) INTO v_count
    FROM resource_request r
    LEFT JOIN hod_review h ON h.request_id = r.request_id
    LEFT JOIN evaluation e ON e.request_id = r.request_id
    LEFT JOIN (
        SELECT request_id,
               COUNT(CASE WHEN decision_stage = 'SUBMISSION' THEN 1 END) AS submissions,
               COUNT(CASE WHEN decision_stage = 'HOD_REVIEW' THEN 1 END) AS reviews,
               COUNT(CASE WHEN decision_stage = 'EVALUATION' THEN 1 END) AS evaluations,
               COUNT(CASE WHEN decision_stage = 'FINAL_DECISION' THEN 1 END) AS decisions,
               MAX(new_status) KEEP (DENSE_RANK LAST ORDER BY log_id) AS last_status
        FROM decision_log GROUP BY request_id
    ) l ON l.request_id = r.request_id
    WHERE l.request_id IS NULL OR l.submissions <> 1 OR l.last_status <> r.request_status
       OR l.reviews <> CASE WHEN h.review_id IS NULL THEN 0 ELSE 1 END
       OR l.evaluations <> CASE WHEN e.evaluation_id IS NULL THEN 0 ELSE 1 END
       OR l.decisions <> CASE WHEN e.evaluation_id IS NOT NULL AND r.request_status IN
                               ('APPROVED', 'REJECTED', 'ESCALATED') THEN 1 ELSE 0 END;
    expect('Requests with missing or inconsistent stages', v_count, 0);
    SELECT COUNT(*) INTO v_count FROM hod_review;
    expect('HOD review records', v_count, 5);
    SELECT COUNT(*) INTO v_count FROM decision_log;
    expect('Decision history records', v_count, 37);
    SELECT COUNT(*) INTO v_count
    FROM (
        SELECT previous_status, LAG(new_status) OVER (PARTITION BY request_id ORDER BY log_id) AS preceding_status
        FROM decision_log
    )
    WHERE NVL(previous_status, '-') <> NVL(preceding_status, '-');
    expect('Broken links between decision stages', v_count, 0);
    DBMS_OUTPUT.PUT_LINE('Final verification passed.');
END;
/

COLUMN resource_description FORMAT A35
COLUMN request_status FORMAT A19
SELECT r.resource_description, r.request_status, t.committed_amount
FROM resource_request r JOIN budget_transaction t ON t.request_id = r.request_id
ORDER BY r.request_id;

PROMPT Requests still awaiting final processing
EXEC pending_request_report
