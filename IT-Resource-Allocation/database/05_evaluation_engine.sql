PROMPT ========================================
PROMPT MODULE 05 - EVALUATION AND FINAL DECISIONS
PROMPT ========================================

CREATE OR REPLACE PROCEDURE evaluate_request (
    p_request_id NUMBER,
    p_evaluator_id NUMBER,
    p_business NUMBER DEFAULT NULL,
    p_urgency NUMBER DEFAULT NULL,
    p_productivity NUMBER DEFAULT NULL,
    p_compliance NUMBER DEFAULT NULL,
    p_cost_effectiveness NUMBER DEFAULT NULL,
    p_finalize CHAR DEFAULT 'Y',
    p_note VARCHAR2 DEFAULT NULL
)
IS
    v_evaluation_id NUMBER;
    v_employee_id NUMBER;
    v_budget_id NUMBER;
    v_locked_budget NUMBER;
    v_cost NUMBER;
    v_available NUMBER;
    v_score NUMBER;
    v_rating NUMBER;
    v_senior CHAR(1);
    v_role VARCHAR2(20);
    v_old_status VARCHAR2(30);
    v_new_status VARCHAR2(30);
    v_category VARCHAR2(10);
    v_reason VARCHAR2(1000);
    v_threshold CONSTANT NUMBER := 70;
BEGIN
    SAVEPOINT evaluation_sp;
    SELECT system_role INTO v_role
    FROM employee
    WHERE employee_id = p_evaluator_id;
    IF v_role <> 'IT_ADMIN' THEN
        RAISE_APPLICATION_ERROR(-20012,
            'Only IT administrators can evaluate requests.');
    END IF;
    IF p_finalize IS NULL OR p_finalize NOT IN ('Y', 'N') THEN
        RAISE_APPLICATION_ERROR(-20013,
            'Invalid finalization option.');
    END IF;
    SELECT employee_id, budget_id,
           estimated_cost, request_status
    INTO v_employee_id, v_budget_id,
         v_cost, v_old_status
    FROM resource_request
    WHERE request_id = p_request_id
    FOR UPDATE;
    IF v_old_status = 'PENDING_EVALUATION' THEN
        v_evaluation_id := seq_evaluation.NEXTVAL;
        INSERT INTO evaluation (
            evaluation_id, request_id, evaluator_id,
            total_score, threshold_used, score_category
        )
        VALUES (
            v_evaluation_id, p_request_id, p_evaluator_id,
            0, v_threshold, 'POOR'
        );
        FOR r IN (
            SELECT rule_id, rule_name, weight
            FROM evaluation_rule
            WHERE is_active = 'Y'
        )
        LOOP
            CASE r.rule_name
                WHEN 'Business Value' THEN
                    v_rating := p_business;
                WHEN 'Urgency' THEN
                    v_rating := p_urgency;
                WHEN 'Productivity Improvement' THEN
                    v_rating := p_productivity;
                WHEN 'Compliance and Risk' THEN
                    v_rating := p_compliance;
                WHEN 'Cost Effectiveness' THEN
                    v_rating := p_cost_effectiveness;
                ELSE
                    v_rating := NULL;
            END CASE;
            IF v_rating IS NULL OR v_rating NOT BETWEEN 1 AND 5
                OR v_rating <> TRUNC(v_rating) THEN
                RAISE_APPLICATION_ERROR(-20014,
                    'Invalid rating for ' || r.rule_name);
            END IF;
            INSERT INTO rule_result (
                result_id, evaluation_id, rule_id,
                rating, weight_applied, explanation
            )
            VALUES (
                seq_result.NEXTVAL, v_evaluation_id,
                r.rule_id, v_rating, r.weight,
                r.rule_name || ' rated ' || v_rating || '/5'
            );
        END LOOP;
        v_score := calculate_score(v_evaluation_id);
        IF v_score >= v_threshold THEN
            v_category := 'GOOD';
        ELSE
            v_category := 'POOR';
        END IF;
        UPDATE evaluation
        SET total_score = v_score,
            score_category = v_category
        WHERE evaluation_id = v_evaluation_id;
        UPDATE resource_request
        SET request_status = 'EVALUATED',
            status_reason = 'Evaluation completed.'
        WHERE request_id = p_request_id;
        INSERT INTO decision_log (
            log_id, request_id, performed_by,
            decision_stage, previous_status,
            new_status, explanation
        )
        VALUES (
            seq_log.NEXTVAL, p_request_id, p_evaluator_id,
            'EVALUATION', 'PENDING_EVALUATION',
            'EVALUATED', 'Evaluation score: ' || v_score
        );
    ELSIF v_old_status = 'EVALUATED' THEN
        IF p_finalize = 'N' OR p_business IS NOT NULL
            OR p_urgency IS NOT NULL OR p_productivity IS NOT NULL
            OR p_compliance IS NOT NULL
            OR p_cost_effectiveness IS NOT NULL THEN
            RAISE_APPLICATION_ERROR(-20015,
                'Request is already evaluated.');
        END IF;
        SELECT total_score, score_category
        INTO v_score, v_category
        FROM evaluation
        WHERE request_id = p_request_id;
    ELSE
        RAISE_APPLICATION_ERROR(-20016,
            'Request is not eligible for evaluation.');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Evaluation score: ' || v_score);
    DBMS_OUTPUT.PUT_LINE('Score category: ' || v_category);
    IF p_finalize = 'N' THEN
        DBMS_OUTPUT.PUT_LINE('Awaiting final processing.');
        RETURN;
    END IF;
    SELECT budget_id INTO v_locked_budget
    FROM annual_budget
    WHERE budget_id = v_budget_id
    FOR UPDATE;
    v_available := get_available_budget(v_budget_id);
    IF v_available < 0 THEN
        RAISE_APPLICATION_ERROR(-20017,
            'Invalid negative budget balance.');
    END IF;
    SELECT is_senior INTO v_senior
    FROM employee
    WHERE employee_id = v_employee_id;
    IF v_category = 'GOOD' THEN
        IF v_available >= v_cost THEN
            v_new_status := 'APPROVED';
            v_reason := 'Good score and sufficient budget.';
        ELSE
            v_new_status := 'ESCALATED';
            v_reason := 'Good score but insufficient budget.';
        END IF;
    ELSIF v_senior = 'Y' THEN
        v_new_status := 'ESCALATED';
        v_reason := 'Poor score with seniority exception.';
    ELSE
        v_new_status := 'REJECTED';
        v_reason := 'Evaluation threshold not met.';
        IF p_note IS NOT NULL THEN
            v_reason := SUBSTR(v_reason || ' ' || p_note, 1, 1000);
        END IF;
    END IF;
    UPDATE resource_request
    SET request_status = v_new_status,
        status_reason = v_reason
    WHERE request_id = p_request_id;
    IF v_new_status = 'APPROVED' THEN
        INSERT INTO budget_transaction (
            transaction_id, budget_id,
            request_id, committed_amount
        )
        VALUES (
            seq_transaction.NEXTVAL, v_budget_id,
            p_request_id, v_cost
        );
    ELSIF v_new_status = 'ESCALATED' THEN
        INSERT INTO escalation (
            escalation_id, request_id, escalation_reason
        )
        VALUES (
            seq_escalation.NEXTVAL,
            p_request_id, v_reason
        );
    END IF;
    INSERT INTO decision_log (
        log_id, request_id, decision_stage,
        previous_status, new_status, explanation,
        budget_at_decision, seniority_at_decision
    )
    VALUES (
        seq_log.NEXTVAL, p_request_id, 'FINAL_DECISION',
        'EVALUATED', v_new_status, v_reason,
        v_available, v_senior
    );
    DBMS_OUTPUT.PUT_LINE('Decision: ' || v_new_status);
    DBMS_OUTPUT.PUT_LINE('Reason: ' || v_reason);
    DBMS_OUTPUT.PUT_LINE('Remaining budget: ' ||
        get_available_budget(v_budget_id));
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO evaluation_sp;
        RAISE_APPLICATION_ERROR(-20018,
            'Required record not found.');
    WHEN OTHERS THEN
        ROLLBACK TO evaluation_sp;
        RAISE;
END;
/

SHOW ERRORS PROCEDURE EVALUATE_REQUEST

SELECT object_name, object_type, status
FROM user_objects
WHERE (object_name = 'EVALUATE_REQUEST' AND object_type = 'PROCEDURE')
ORDER BY object_type, object_name;

DECLARE
    v_valid NUMBER;
    v_errors NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_valid
    FROM user_objects
    WHERE status = 'VALID'
      AND ((object_name = 'EVALUATE_REQUEST' AND object_type = 'PROCEDURE'));
    SELECT COUNT(*) INTO v_errors
    FROM user_errors
    WHERE attribute = 'ERROR'
      AND name IN ('EVALUATE_REQUEST');
    IF v_valid <> 1 OR v_errors <> 0 THEN
        RAISE_APPLICATION_ERROR(-20105, 'A required object is missing, invalid, or has compilation errors.');
    END IF;
END;
/
