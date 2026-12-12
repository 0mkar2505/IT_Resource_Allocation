PROMPT ========================================
PROMPT MODULE 11 - READ-ONLY REPORT QUERIES
PROMPT ========================================

COLUMN resource_description FORMAT A35
COLUMN employee_name FORMAT A23
COLUMN department_name FORMAT A25
COLUMN request_status FORMAT A19
COLUMN escalation_reason FORMAT A52 WORD_WRAPPED
COLUMN escalation_status FORMAT A17
COLUMN decision_stage FORMAT A14
COLUMN previous_status FORMAT A19
COLUMN new_status FORMAT A19
COLUMN explanation_text FORMAT A52 WORD_WRAPPED
COLUMN rule_name FORMAT A28

PROMPT All resource requests
SELECT request_id, resource_description, employee_name, department_name, estimated_cost,
       total_score, request_status
FROM request_details_view
ORDER BY request_id;

PROMPT Pending requests across all three processing stages
SELECT request_id, resource_description, request_status, submitted_at
FROM request_details_view
WHERE request_status IN ('PENDING_HOD', 'PENDING_EVALUATION', 'EVALUATED')
ORDER BY submitted_at, request_id;

PROMPT Requests awaiting HOD review
SELECT request_id, resource_description, department_name, urgency
FROM request_details_view
WHERE request_status = 'PENDING_HOD'
ORDER BY submitted_at, request_id;

PROMPT Requests awaiting scoring by IT
SELECT request_id, resource_description, department_name, urgency
FROM request_details_view
WHERE request_status = 'PENDING_EVALUATION'
ORDER BY submitted_at, request_id;

PROMPT Evaluated requests awaiting final processing
SELECT request_id, resource_description, employee_name, total_score
FROM request_details_view
WHERE request_status = 'EVALUATED'
ORDER BY total_score DESC, submitted_at, request_id;

PROMPT Approved requests and the actual committed amounts
SELECT r.request_id, r.resource_description, r.department_name, t.committed_amount
FROM request_details_view r
JOIN budget_transaction t ON t.request_id = r.request_id
WHERE r.request_status = 'APPROVED'
ORDER BY r.request_id;

PROMPT Rejected requests and their decision explanations
SELECT request_id, resource_description, total_score, status_reason AS explanation_text
FROM request_details_view
WHERE request_status = 'REJECTED'
ORDER BY request_id;

PROMPT Escalated requests referred for VP consideration
SELECT r.request_id, r.resource_description, r.total_score,
       e.escalation_reason, e.escalation_status
FROM request_details_view r
JOIN escalation e ON e.request_id = r.request_id
WHERE r.request_status = 'ESCALATED'
ORDER BY r.request_id;

PROMPT Actual commitments and remaining discretionary budget by financial year
SELECT b.financial_year, b.allocated_amount, b.earmarked_amount,
       b.allocated_amount - b.earmarked_amount AS discretionary,
       NVL(SUM(t.committed_amount), 0) AS total_committed,
       get_available_budget(b.budget_id) AS remaining_budget
FROM annual_budget b
LEFT JOIN budget_transaction t ON t.budget_id = b.budget_id
GROUP BY b.budget_id, b.financial_year, b.allocated_amount, b.earmarked_amount
ORDER BY b.financial_year;

PROMPT Priority ranking by descending score, submission time and request ID
SELECT ROW_NUMBER() OVER (ORDER BY total_score DESC, submitted_at, request_id) AS priority,
       request_id, resource_description, estimated_cost, total_score
FROM request_details_view
WHERE request_status = 'EVALUATED'
ORDER BY priority;

PROMPT Department commitments by financial year, including departments with zero commitments
WITH commitments AS (
    SELECT t.budget_id, r.department_id, SUM(t.committed_amount) AS total_committed
    FROM budget_transaction t
    JOIN resource_request r ON r.request_id = t.request_id
    GROUP BY t.budget_id, r.department_id
)
SELECT b.financial_year, d.department_name, NVL(c.total_committed, 0) AS total_committed
FROM annual_budget b
CROSS JOIN department d
LEFT JOIN commitments c ON c.department_id = d.department_id AND c.budget_id = b.budget_id
ORDER BY b.financial_year, d.department_name;

PROMPT Decision history and explanations in event order for each request
SELECT l.request_id, l.decision_stage, l.previous_status, l.new_status,
       l.performed_by, l.budget_at_decision, l.explanation AS explanation_text
FROM decision_log l
ORDER BY l.request_id, l.log_id;

PROMPT Individual evaluation criterion results and awarded scores
SELECT e.request_id, er.rule_name, rr.rating, rr.weight_applied, rr.awarded_score, rr.explanation AS explanation_text
FROM evaluation e
JOIN rule_result rr ON rr.evaluation_id = e.evaluation_id
JOIN evaluation_rule er ON er.rule_id = rr.rule_id
ORDER BY e.request_id, er.rule_id;
