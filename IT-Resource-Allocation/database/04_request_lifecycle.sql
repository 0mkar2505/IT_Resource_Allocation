PROMPT ========================================
PROMPT MODULE 04 - SUBMISSION AND HOD REVIEW
PROMPT ========================================

CREATE OR REPLACE PROCEDURE submit_request (
    p_employee_id NUMBER,
    p_category_id NUMBER,
    p_budget_id NUMBER,
    p_description VARCHAR2,
    p_quantity NUMBER,
    p_cost NUMBER,
    p_justification VARCHAR2,
    p_benefit VARCHAR2,
    p_urgency VARCHAR2,
    p_previous_request_id NUMBER DEFAULT NULL
)
IS
    v_request_id NUMBER;
    v_department_id NUMBER;
    v_hod_id NUMBER;
    v_status VARCHAR2(30);
    v_reason VARCHAR2(1000);
    v_count NUMBER;
BEGIN
    SAVEPOINT submit_sp;
    SELECT e.department_id, d.hod_employee_id
    INTO v_department_id, v_hod_id
    FROM employee e
    JOIN department d
    ON e.department_id = d.department_id
    WHERE e.employee_id = p_employee_id;
    IF p_quantity IS NULL OR p_quantity <= 0
        OR p_quantity <> TRUNC(p_quantity)
        OR p_cost IS NULL OR p_cost <= 0 THEN
        RAISE_APPLICATION_ERROR(-20003,
            'Invalid quantity or cost.');
    END IF;
    IF v_hod_id IS NULL THEN
        RAISE_APPLICATION_ERROR(-20004,
            'Department has no assigned HOD.');
    END IF;
    IF p_previous_request_id IS NOT NULL THEN
        SELECT COUNT(*) INTO v_count
        FROM resource_request
        WHERE request_id = p_previous_request_id
        AND employee_id = p_employee_id
        AND request_status = 'REJECTED';
        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20005,
                'Invalid previous request.');
        END IF;
    END IF;
    IF p_employee_id = v_hod_id THEN
        v_status := 'PENDING_EVALUATION';
        v_reason := 'HOD review not required - HOD initiated request.';
    ELSE
        v_status := 'PENDING_HOD';
        v_reason := 'Awaiting departmental HOD review.';
    END IF;
    v_request_id := seq_request.NEXTVAL;
    INSERT INTO resource_request (
        request_id, employee_id, department_id,
        category_id, budget_id, previous_request_id,
        resource_description, quantity, estimated_cost,
        justification, expected_benefit, urgency,
        request_status, status_reason
    )
    VALUES (
        v_request_id, p_employee_id, v_department_id,
        p_category_id, p_budget_id, p_previous_request_id,
        p_description, p_quantity, p_cost,
        p_justification, p_benefit, UPPER(TRIM(p_urgency)),
        v_status, v_reason
    );
    INSERT INTO decision_log (
        log_id, request_id, performed_by,
        decision_stage, new_status, explanation
    )
    VALUES (
        seq_log.NEXTVAL, v_request_id, p_employee_id,
        'SUBMISSION', v_status, v_reason
    );
    DBMS_OUTPUT.PUT_LINE('Request submitted successfully.');
    DBMS_OUTPUT.PUT_LINE('Request ID: ' || v_request_id);
    DBMS_OUTPUT.PUT_LINE('Status: ' || v_status);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO submit_sp;
        RAISE_APPLICATION_ERROR(-20006, 'Employee not found.');
    WHEN OTHERS THEN
        ROLLBACK TO submit_sp;
        RAISE;
END;
/

SHOW ERRORS PROCEDURE SUBMIT_REQUEST

CREATE OR REPLACE PROCEDURE review_request (
    p_request_id NUMBER,
    p_hod_id NUMBER,
    p_decision VARCHAR2,
    p_reason VARCHAR2
)
IS
    v_department_id NUMBER;
    v_employee_id NUMBER;
    v_hod_id NUMBER;
    v_old_status VARCHAR2(30);
    v_new_status VARCHAR2(30);
    v_decision VARCHAR2(20);
BEGIN
    SAVEPOINT review_sp;
    SELECT department_id, employee_id, request_status
    INTO v_department_id, v_employee_id, v_old_status
    FROM resource_request
    WHERE request_id = p_request_id
    FOR UPDATE;
    SELECT hod_employee_id INTO v_hod_id
    FROM department
    WHERE department_id = v_department_id;
    IF p_hod_id IS NULL OR v_hod_id IS NULL
        OR p_hod_id <> v_hod_id
        OR p_hod_id = v_employee_id THEN
        RAISE_APPLICATION_ERROR(-20007,
            'Unauthorized HOD review.');
    END IF;
    IF v_old_status <> 'PENDING_HOD' THEN
        RAISE_APPLICATION_ERROR(-20008,
            'Request is not awaiting HOD review.');
    END IF;
    v_decision := UPPER(TRIM(p_decision));
    IF p_reason IS NULL OR TRIM(p_reason) IS NULL THEN
        RAISE_APPLICATION_ERROR(-20009,
            'A review reason is required.');
    END IF;
    IF v_decision = 'APPROVED' THEN
        v_new_status := 'PENDING_EVALUATION';
    ELSIF v_decision = 'REJECTED' THEN
        v_new_status := 'REJECTED';
    ELSE
        RAISE_APPLICATION_ERROR(-20010,
            'Invalid HOD decision.');
    END IF;
    INSERT INTO hod_review (
        review_id, request_id, hod_employee_id,
        decision, reason
    )
    VALUES (
        seq_review.NEXTVAL, p_request_id, p_hod_id,
        v_decision, p_reason
    );
    UPDATE resource_request
    SET request_status = v_new_status,
        status_reason = p_reason
    WHERE request_id = p_request_id;
    INSERT INTO decision_log (
        log_id, request_id, performed_by,
        decision_stage, previous_status,
        new_status, explanation
    )
    VALUES (
        seq_log.NEXTVAL, p_request_id, p_hod_id,
        'HOD_REVIEW', v_old_status,
        v_new_status, p_reason
    );
    DBMS_OUTPUT.PUT_LINE('HOD decision: ' || v_decision);
    DBMS_OUTPUT.PUT_LINE('Request status: ' || v_new_status);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO review_sp;
        RAISE_APPLICATION_ERROR(-20011, 'Request not found.');
    WHEN OTHERS THEN
        ROLLBACK TO review_sp;
        RAISE;
END;
/

SHOW ERRORS PROCEDURE REVIEW_REQUEST

SELECT object_name, object_type, status
FROM user_objects
WHERE (object_name = 'SUBMIT_REQUEST' AND object_type = 'PROCEDURE') OR
      (object_name = 'REVIEW_REQUEST' AND object_type = 'PROCEDURE')
ORDER BY object_type, object_name;

DECLARE
    v_valid NUMBER;
    v_errors NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_valid
    FROM user_objects
    WHERE status = 'VALID'
      AND ((object_name = 'SUBMIT_REQUEST' AND object_type = 'PROCEDURE') OR
      (object_name = 'REVIEW_REQUEST' AND object_type = 'PROCEDURE'));
    SELECT COUNT(*) INTO v_errors
    FROM user_errors
    WHERE attribute = 'ERROR'
      AND name IN ('SUBMIT_REQUEST', 'REVIEW_REQUEST');
    IF v_valid <> 2 OR v_errors <> 0 THEN
        RAISE_APPLICATION_ERROR(-20104, 'A required object is missing, invalid, or has compilation errors.');
    END IF;
END;
/
