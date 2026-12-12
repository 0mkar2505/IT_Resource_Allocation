PROMPT ========================================
PROMPT MODULE 06 - STATUS TRIGGER AND PACKAGE
PROMPT ========================================

CREATE OR REPLACE TRIGGER trg_request_status
BEFORE UPDATE OF request_status ON resource_request
FOR EACH ROW
BEGIN
    IF :OLD.request_status <> :NEW.request_status THEN
        IF :OLD.request_status = 'PENDING_HOD'
            AND :NEW.request_status IN ('PENDING_EVALUATION', 'REJECTED') THEN
            NULL;
        ELSIF :OLD.request_status = 'PENDING_EVALUATION'
            AND :NEW.request_status = 'EVALUATED' THEN
            NULL;
        ELSIF :OLD.request_status = 'EVALUATED'
            AND :NEW.request_status IN ('APPROVED', 'REJECTED', 'ESCALATED') THEN
            NULL;
        ELSE
            RAISE_APPLICATION_ERROR(-20019,
                'Invalid request status transition.');
        END IF;
    END IF;
END;
/

SHOW ERRORS TRIGGER TRG_REQUEST_STATUS

CREATE OR REPLACE PACKAGE resource_request_pkg AS
    PROCEDURE submit (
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
    );
    PROCEDURE review (
        p_request_id NUMBER,
        p_hod_id NUMBER,
        p_decision VARCHAR2,
        p_reason VARCHAR2
    );
    PROCEDURE evaluate (
        p_request_id NUMBER,
        p_evaluator_id NUMBER,
        p_business NUMBER DEFAULT NULL,
        p_urgency NUMBER DEFAULT NULL,
        p_productivity NUMBER DEFAULT NULL,
        p_compliance NUMBER DEFAULT NULL,
        p_cost_effectiveness NUMBER DEFAULT NULL,
        p_finalize CHAR DEFAULT 'Y',
        p_note VARCHAR2 DEFAULT NULL
    );
    FUNCTION available_budget (
        p_budget_id NUMBER
    ) RETURN NUMBER;
    FUNCTION score (
        p_evaluation_id NUMBER
    ) RETURN NUMBER;
END resource_request_pkg;
/

SHOW ERRORS PACKAGE RESOURCE_REQUEST_PKG

CREATE OR REPLACE PACKAGE BODY resource_request_pkg AS
    PROCEDURE submit (
        p_employee_id NUMBER,
        p_category_id NUMBER,
        p_budget_id NUMBER,
        p_description VARCHAR2,
        p_quantity NUMBER,
        p_cost NUMBER,
        p_justification VARCHAR2,
        p_benefit VARCHAR2,
        p_urgency VARCHAR2,
        p_previous_request_id NUMBER
    )
    IS
    BEGIN
        submit_request(
            p_employee_id, p_category_id,
            p_budget_id, p_description,
            p_quantity, p_cost,
            p_justification, p_benefit,
            p_urgency, p_previous_request_id
        );
    END submit;
    PROCEDURE review (
        p_request_id NUMBER,
        p_hod_id NUMBER,
        p_decision VARCHAR2,
        p_reason VARCHAR2
    )
    IS
    BEGIN
        review_request(
            p_request_id, p_hod_id,
            p_decision, p_reason
        );
    END review;
    PROCEDURE evaluate (
        p_request_id NUMBER,
        p_evaluator_id NUMBER,
        p_business NUMBER,
        p_urgency NUMBER,
        p_productivity NUMBER,
        p_compliance NUMBER,
        p_cost_effectiveness NUMBER,
        p_finalize CHAR,
        p_note VARCHAR2
    )
    IS
    BEGIN
        evaluate_request(
            p_request_id, p_evaluator_id,
            p_business, p_urgency,
            p_productivity, p_compliance,
            p_cost_effectiveness,
            p_finalize, p_note
        );
    END evaluate;
    FUNCTION available_budget (
        p_budget_id NUMBER
    )
    RETURN NUMBER
    IS
    BEGIN
        RETURN get_available_budget(p_budget_id);
    END available_budget;
    FUNCTION score (
        p_evaluation_id NUMBER
    )
    RETURN NUMBER
    IS
    BEGIN
        RETURN calculate_score(p_evaluation_id);
    END score;
END resource_request_pkg;
/

SHOW ERRORS PACKAGE BODY RESOURCE_REQUEST_PKG

SELECT object_name, object_type, status
FROM user_objects
WHERE (object_name = 'TRG_REQUEST_STATUS' AND object_type = 'TRIGGER') OR
      (object_name = 'RESOURCE_REQUEST_PKG' AND object_type = 'PACKAGE') OR
      (object_name = 'RESOURCE_REQUEST_PKG' AND object_type = 'PACKAGE BODY')
ORDER BY object_type, object_name;

DECLARE
    v_valid NUMBER;
    v_errors NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_valid
    FROM user_objects
    WHERE status = 'VALID'
      AND ((object_name = 'TRG_REQUEST_STATUS' AND object_type = 'TRIGGER') OR
      (object_name = 'RESOURCE_REQUEST_PKG' AND object_type = 'PACKAGE') OR
      (object_name = 'RESOURCE_REQUEST_PKG' AND object_type = 'PACKAGE BODY'));
    SELECT COUNT(*) INTO v_errors
    FROM user_errors
    WHERE attribute = 'ERROR'
      AND name IN ('TRG_REQUEST_STATUS', 'RESOURCE_REQUEST_PKG');
    IF v_valid <> 3 OR v_errors <> 0 THEN
        RAISE_APPLICATION_ERROR(-20106, 'A required object is missing, invalid, or has compilation errors.');
    END IF;
END;
/
