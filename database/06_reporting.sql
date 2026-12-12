PROMPT ========================================
PROMPT MODULE 06 - REPORTING OBJECTS
PROMPT ========================================

CREATE OR REPLACE PROCEDURE pending_request_report
IS
    CURSOR c_requests IS
        SELECT r.request_id, e.employee_name,
               r.resource_description, r.estimated_cost,
               ev.total_score
        FROM resource_request r
        JOIN employee e ON r.employee_id = e.employee_id
        JOIN evaluation ev ON r.request_id = ev.request_id
        WHERE r.request_status = 'EVALUATED'
        ORDER BY ev.total_score DESC, r.submitted_at, r.request_id;
    v_request c_requests%ROWTYPE;
BEGIN
    OPEN c_requests;
    LOOP
        FETCH c_requests INTO v_request;
        EXIT WHEN c_requests%NOTFOUND;
        DBMS_OUTPUT.PUT_LINE('Rank: ' || c_requests%ROWCOUNT);
        DBMS_OUTPUT.PUT_LINE('Request ID: ' || v_request.request_id);
        DBMS_OUTPUT.PUT_LINE('Employee: ' || v_request.employee_name);
        DBMS_OUTPUT.PUT_LINE('Resource: ' || v_request.resource_description);
        DBMS_OUTPUT.PUT_LINE('Cost: ' || v_request.estimated_cost);
        DBMS_OUTPUT.PUT_LINE('Score: ' || v_request.total_score);
        DBMS_OUTPUT.PUT_LINE('--------------------------------');
    END LOOP;
    IF c_requests%ROWCOUNT = 0 THEN
        DBMS_OUTPUT.PUT_LINE('No evaluated requests awaiting decisions.');
    END IF;
    CLOSE c_requests;
EXCEPTION
    WHEN OTHERS THEN
        IF c_requests%ISOPEN THEN
            CLOSE c_requests;
        END IF;
        RAISE;
END;
/

SHOW ERRORS PROCEDURE PENDING_REQUEST_REPORT

CREATE OR REPLACE VIEW request_details_view AS
SELECT r.request_id,
       e.employee_name,
       d.department_name,
       c.category_name,
       r.resource_description,
       r.quantity,
       r.estimated_cost,
       r.urgency,
       ev.total_score,
       ev.score_category,
       r.request_status,
       r.status_reason,
       r.submitted_at
FROM resource_request r
JOIN employee e ON r.employee_id = e.employee_id
JOIN department d ON r.department_id = d.department_id
JOIN resource_category c ON r.category_id = c.category_id
LEFT JOIN evaluation ev ON r.request_id = ev.request_id;

CREATE INDEX idx_request_employee
ON resource_request(employee_id);

CREATE SYNONYM req_details
FOR request_details_view;

SELECT object_name, object_type, status
FROM user_objects
WHERE (object_name = 'PENDING_REQUEST_REPORT' AND object_type = 'PROCEDURE') OR
      (object_name = 'REQUEST_DETAILS_VIEW' AND object_type = 'VIEW') OR
      (object_name = 'IDX_REQUEST_EMPLOYEE' AND object_type = 'INDEX') OR
      (object_name = 'REQ_DETAILS' AND object_type = 'SYNONYM')
ORDER BY object_type, object_name;

DECLARE
    v_valid NUMBER;
    v_errors NUMBER;
    v_matches NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_valid
    FROM user_objects
    WHERE status = 'VALID'
      AND ((object_name = 'PENDING_REQUEST_REPORT' AND object_type = 'PROCEDURE') OR
      (object_name = 'REQUEST_DETAILS_VIEW' AND object_type = 'VIEW') OR
      (object_name = 'IDX_REQUEST_EMPLOYEE' AND object_type = 'INDEX') OR
      (object_name = 'REQ_DETAILS' AND object_type = 'SYNONYM'));
    SELECT COUNT(*) INTO v_errors
    FROM user_errors
    WHERE attribute = 'ERROR'
      AND name IN ('PENDING_REQUEST_REPORT', 'REQUEST_DETAILS_VIEW', 'IDX_REQUEST_EMPLOYEE', 'REQ_DETAILS');
    IF v_valid <> 4 OR v_errors <> 0 THEN
        RAISE_APPLICATION_ERROR(-20107, 'A required object is missing, invalid, or has compilation errors.');
    END IF;
    SELECT COUNT(*) INTO v_matches FROM user_ind_columns
    WHERE index_name = 'IDX_REQUEST_EMPLOYEE' AND table_name = 'RESOURCE_REQUEST'
      AND column_name = 'EMPLOYEE_ID' AND column_position = 1;
    IF v_matches <> 1 THEN
        RAISE_APPLICATION_ERROR(-20107, 'The request index does not lead with EMPLOYEE_ID.');
    END IF;
    SELECT COUNT(*) INTO v_matches FROM user_synonyms
    WHERE synonym_name = 'REQ_DETAILS' AND table_name = 'REQUEST_DETAILS_VIEW'
      AND table_owner = SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') AND db_link IS NULL;
    IF v_matches <> 1 THEN
        RAISE_APPLICATION_ERROR(-20107, 'REQ_DETAILS is not a local synonym for REQUEST_DETAILS_VIEW.');
    END IF;
END;
/
