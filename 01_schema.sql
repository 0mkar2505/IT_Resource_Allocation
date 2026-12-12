PROMPT ========================================
PROMPT MODULE 01 - DATABASE STRUCTURE AND SEED DATA
PROMPT ========================================

-- Create the circular HOD foreign key after both parent tables.
CREATE TABLE department (
    department_id NUMBER PRIMARY KEY,
    department_name VARCHAR2(100) NOT NULL UNIQUE,
    hod_employee_id NUMBER
);

CREATE TABLE employee (
    employee_id NUMBER PRIMARY KEY,
    department_id NUMBER NOT NULL,
    employee_name VARCHAR2(100) NOT NULL,
    email VARCHAR2(150) NOT NULL UNIQUE,
    designation VARCHAR2(100) NOT NULL,
    is_senior CHAR(1) DEFAULT 'N' NOT NULL,
    system_role VARCHAR2(20) DEFAULT 'EMPLOYEE' NOT NULL,
    CONSTRAINT fk_emp_department
        FOREIGN KEY (department_id)
        REFERENCES department(department_id),
    CONSTRAINT chk_emp_seniority
        CHECK (is_senior IN ('Y', 'N')),
    CONSTRAINT chk_emp_role
        CHECK (system_role IN ('EMPLOYEE', 'IT_ADMIN', 'VP')),
    CONSTRAINT uq_emp_department
        UNIQUE (department_id, employee_id)
);

ALTER TABLE department
ADD CONSTRAINT fk_dept_hod
FOREIGN KEY (department_id, hod_employee_id)
REFERENCES employee(department_id, employee_id);

CREATE TABLE resource_category (
    category_id NUMBER PRIMARY KEY,
    category_name VARCHAR2(100) NOT NULL UNIQUE,
    description VARCHAR2(300)
);

CREATE TABLE annual_budget (
    budget_id NUMBER PRIMARY KEY,
    financial_year NUMBER(4) NOT NULL UNIQUE,
    allocated_amount NUMBER(14,2) NOT NULL,
    earmarked_amount NUMBER(14,2) DEFAULT 0 NOT NULL,
    entered_by_employee_id NUMBER NOT NULL,
    created_at DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT fk_budget_employee
        FOREIGN KEY (entered_by_employee_id)
        REFERENCES employee(employee_id),
    CONSTRAINT chk_allocated_amount
        CHECK (allocated_amount > 0),
    CONSTRAINT chk_earmarked_amount
        CHECK (earmarked_amount >= 0
            AND earmarked_amount <= allocated_amount)
);

CREATE TABLE resource_request (
    request_id NUMBER PRIMARY KEY,
    employee_id NUMBER NOT NULL,
    department_id NUMBER NOT NULL,
    category_id NUMBER NOT NULL,
    budget_id NUMBER NOT NULL,
    previous_request_id NUMBER,
    resource_description VARCHAR2(300) NOT NULL,
    quantity NUMBER(6) NOT NULL,
    estimated_cost NUMBER(14,2) NOT NULL,
    justification VARCHAR2(1000) NOT NULL,
    expected_benefit VARCHAR2(1000) NOT NULL,
    urgency VARCHAR2(20) NOT NULL,
    request_status VARCHAR2(30) DEFAULT 'PENDING_HOD' NOT NULL,
    status_reason VARCHAR2(1000),
    submitted_at DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT fk_req_employee
        FOREIGN KEY (employee_id)
        REFERENCES employee(employee_id),
    CONSTRAINT fk_req_department
        FOREIGN KEY (department_id)
        REFERENCES department(department_id),
    CONSTRAINT fk_req_category
        FOREIGN KEY (category_id)
        REFERENCES resource_category(category_id),
    CONSTRAINT fk_req_budget
        FOREIGN KEY (budget_id)
        REFERENCES annual_budget(budget_id),
    CONSTRAINT fk_previous_request
        FOREIGN KEY (previous_request_id)
        REFERENCES resource_request(request_id),
    CONSTRAINT chk_req_quantity
        CHECK (quantity > 0),
    CONSTRAINT chk_req_cost
        CHECK (estimated_cost > 0),
    CONSTRAINT chk_req_urgency
        CHECK (urgency IN ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL')),
    CONSTRAINT chk_req_status
        CHECK (request_status IN (
            'PENDING_HOD',
            'PENDING_EVALUATION',
            'EVALUATED',
            'APPROVED',
            'REJECTED',
            'ESCALATED'
        )),
    CONSTRAINT chk_previous_request
        CHECK (previous_request_id <> request_id)
);

CREATE TABLE hod_review (
    review_id NUMBER PRIMARY KEY,
    request_id NUMBER NOT NULL UNIQUE,
    hod_employee_id NUMBER NOT NULL,
    decision VARCHAR2(20) NOT NULL,
    reason VARCHAR2(1000) NOT NULL,
    reviewed_at DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT fk_review_request
        FOREIGN KEY (request_id)
        REFERENCES resource_request(request_id),
    CONSTRAINT fk_review_hod
        FOREIGN KEY (hod_employee_id)
        REFERENCES employee(employee_id),
    CONSTRAINT chk_review_decision
        CHECK (decision IN ('APPROVED', 'REJECTED'))
);

CREATE TABLE evaluation_rule (
    rule_id NUMBER PRIMARY KEY,
    rule_name VARCHAR2(100) NOT NULL UNIQUE,
    rule_description VARCHAR2(500) NOT NULL,
    weight NUMBER(5,2) NOT NULL,
    is_active CHAR(1) DEFAULT 'Y' NOT NULL,
    CONSTRAINT chk_rule_weight
        CHECK (weight > 0 AND weight <= 100),
    CONSTRAINT chk_rule_active
        CHECK (is_active IN ('Y', 'N'))
);

CREATE TABLE evaluation (
    evaluation_id NUMBER PRIMARY KEY,
    request_id NUMBER NOT NULL UNIQUE,
    evaluator_id NUMBER NOT NULL,
    total_score NUMBER(6,2) NOT NULL,
    threshold_used NUMBER(5,2) DEFAULT 70 NOT NULL,
    score_category VARCHAR2(10) NOT NULL,
    evaluated_at DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT fk_eval_request
        FOREIGN KEY (request_id)
        REFERENCES resource_request(request_id),
    CONSTRAINT fk_eval_employee
        FOREIGN KEY (evaluator_id)
        REFERENCES employee(employee_id),
    CONSTRAINT chk_eval_score
        CHECK (total_score BETWEEN 0 AND 100),
    CONSTRAINT chk_eval_threshold
        CHECK (threshold_used BETWEEN 0 AND 100),
    CONSTRAINT chk_eval_category
        CHECK (
            (score_category = 'GOOD'
                AND total_score >= threshold_used)
            OR
            (score_category = 'POOR'
                AND total_score < threshold_used)
        )
);

CREATE TABLE rule_result (
    result_id NUMBER PRIMARY KEY,
    evaluation_id NUMBER NOT NULL,
    rule_id NUMBER NOT NULL,
    rating NUMBER(1) NOT NULL,
    weight_applied NUMBER(5,2) NOT NULL,
    awarded_score NUMBER(6,2)
        GENERATED ALWAYS AS
        ((rating / 5) * weight_applied) VIRTUAL,
    explanation VARCHAR2(500) NOT NULL,
    CONSTRAINT fk_result_evaluation
        FOREIGN KEY (evaluation_id)
        REFERENCES evaluation(evaluation_id),
    CONSTRAINT fk_result_rule
        FOREIGN KEY (rule_id)
        REFERENCES evaluation_rule(rule_id),
    CONSTRAINT chk_result_rating
        CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT chk_result_weight
        CHECK (weight_applied > 0 AND weight_applied <= 100),
    CONSTRAINT uq_eval_rule
        UNIQUE (evaluation_id, rule_id)
);

CREATE TABLE budget_transaction (
    transaction_id NUMBER PRIMARY KEY,
    budget_id NUMBER NOT NULL,
    request_id NUMBER NOT NULL UNIQUE,
    committed_amount NUMBER(14,2) NOT NULL,
    transaction_date DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT fk_trans_budget
        FOREIGN KEY (budget_id)
        REFERENCES annual_budget(budget_id),
    CONSTRAINT fk_trans_request
        FOREIGN KEY (request_id)
        REFERENCES resource_request(request_id),
    CONSTRAINT chk_committed_amount
        CHECK (committed_amount > 0)
);

CREATE TABLE decision_log (
    log_id NUMBER PRIMARY KEY,
    request_id NUMBER NOT NULL,
    performed_by NUMBER,
    decision_stage VARCHAR2(30) NOT NULL,
    previous_status VARCHAR2(30),
    new_status VARCHAR2(30) NOT NULL,
    explanation VARCHAR2(1000) NOT NULL,
    budget_at_decision NUMBER(14,2),
    seniority_at_decision CHAR(1),
    recorded_at DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT fk_log_request
        FOREIGN KEY (request_id)
        REFERENCES resource_request(request_id),
    CONSTRAINT fk_log_employee
        FOREIGN KEY (performed_by)
        REFERENCES employee(employee_id),
    CONSTRAINT chk_log_seniority
        CHECK (seniority_at_decision IN ('Y', 'N')),
    CONSTRAINT chk_log_budget
        CHECK (budget_at_decision >= 0)
);

CREATE TABLE escalation (
    escalation_id NUMBER PRIMARY KEY,
    request_id NUMBER NOT NULL UNIQUE,
    escalation_reason VARCHAR2(1000) NOT NULL,
    escalation_status VARCHAR2(20) DEFAULT 'REFERRED' NOT NULL,
    escalated_at DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT fk_escalation_request
        FOREIGN KEY (request_id)
        REFERENCES resource_request(request_id),
    CONSTRAINT chk_escalation_status
        CHECK (escalation_status IN ('REFERRED'))
);

-- Allocate IDs with the original sequences.
CREATE SEQUENCE seq_department START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_employee START WITH 101 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_category START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_budget START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_request START WITH 1001 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_review START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_rule START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_evaluation START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_result START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_transaction START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_log START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_escalation START WITH 1 INCREMENT BY 1 NOCACHE;

-- Load seed data in foreign-key order.
INSERT INTO department (department_id, department_name)
VALUES (seq_department.NEXTVAL, 'Information Technology');

INSERT INTO department (department_id, department_name)
VALUES (seq_department.NEXTVAL, 'Finance');

INSERT INTO department (department_id, department_name)
VALUES (seq_department.NEXTVAL, 'Human Resources');

INSERT INTO department (department_id, department_name)
VALUES (seq_department.NEXTVAL, 'Production');

INSERT INTO department (department_id, department_name)
VALUES (seq_department.NEXTVAL, 'Quality Control');

INSERT INTO employee VALUES
(seq_employee.NEXTVAL, 1, 'Rahul Mehta', 'rahul@pharma.example', 'IT Manager', 'N', 'IT_ADMIN');

INSERT INTO employee VALUES
(seq_employee.NEXTVAL, 1, 'Amit Shah', 'amit@pharma.example', 'IT Executive', 'N', 'IT_ADMIN');

INSERT INTO employee VALUES
(seq_employee.NEXTVAL, 2, 'Priya Sharma', 'priya@pharma.example', 'Finance Manager', 'N', 'EMPLOYEE');

INSERT INTO employee VALUES
(seq_employee.NEXTVAL, 2, 'Rohan Patil', 'rohan@pharma.example', 'Finance Executive', 'N', 'EMPLOYEE');

INSERT INTO employee VALUES
(seq_employee.NEXTVAL, 3, 'Sneha Joshi', 'sneha@pharma.example', 'HR Manager', 'N', 'EMPLOYEE');

INSERT INTO employee VALUES
(seq_employee.NEXTVAL, 3, 'Neha Desai', 'neha@pharma.example', 'HR Executive', 'N', 'EMPLOYEE');

INSERT INTO employee VALUES
(seq_employee.NEXTVAL, 4, 'Vikram Rao', 'vikram@pharma.example', 'General Manager', 'Y', 'EMPLOYEE');

INSERT INTO employee VALUES
(seq_employee.NEXTVAL, 4, 'Aditya Kulkarni', 'aditya@pharma.example', 'Production Executive', 'N', 'EMPLOYEE');

INSERT INTO employee VALUES
(seq_employee.NEXTVAL, 5, 'Anjali Gupta', 'anjali@pharma.example', 'Quality Manager', 'N', 'EMPLOYEE');

INSERT INTO employee VALUES
(seq_employee.NEXTVAL, 5, 'Karan Singh', 'karan@pharma.example', 'Senior Manager', 'Y', 'EMPLOYEE');

INSERT INTO employee VALUES
(seq_employee.NEXTVAL, 2, 'Sanjay Verma', 'sanjay@pharma.example', 'Vice President Finance', 'Y', 'VP');

UPDATE department SET hod_employee_id = 101 WHERE department_id = 1;

UPDATE department SET hod_employee_id = 103 WHERE department_id = 2;

UPDATE department SET hod_employee_id = 105 WHERE department_id = 3;

UPDATE department SET hod_employee_id = 107 WHERE department_id = 4;

UPDATE department SET hod_employee_id = 109 WHERE department_id = 5;

INSERT INTO resource_category VALUES
(seq_category.NEXTVAL, 'Hardware', 'Computers, laptops and physical IT equipment');

INSERT INTO resource_category VALUES
(seq_category.NEXTVAL, 'Software', 'Software applications and licenses');

INSERT INTO resource_category VALUES
(seq_category.NEXTVAL, 'Networking', 'Routers, switches and network infrastructure');

INSERT INTO resource_category VALUES
(seq_category.NEXTVAL, 'Security', 'Cybersecurity tools and infrastructure');

INSERT INTO resource_category VALUES
(seq_category.NEXTVAL, 'Data Storage', 'Servers, storage and backup equipment');

INSERT INTO resource_category VALUES
(seq_category.NEXTVAL, 'IT Services', 'Technical support and external IT services');

INSERT INTO annual_budget (
    budget_id,
    financial_year,
    allocated_amount,
    earmarked_amount,
    entered_by_employee_id
)
VALUES (
    seq_budget.NEXTVAL,
    2026,
    9000000,
    3000000,
    101
);

INSERT INTO evaluation_rule VALUES
(seq_rule.NEXTVAL, 'Business Value',
'Contribution towards business objectives and departmental operations', 25, 'Y');

INSERT INTO evaluation_rule VALUES
(seq_rule.NEXTVAL, 'Urgency',
'Impact of delaying the requested resource', 20, 'Y');

INSERT INTO evaluation_rule VALUES
(seq_rule.NEXTVAL, 'Productivity Improvement',
'Expected improvement in efficiency and employee productivity', 20, 'Y');

INSERT INTO evaluation_rule VALUES
(seq_rule.NEXTVAL, 'Compliance and Risk',
'Contribution towards regulatory compliance and risk reduction', 20, 'Y');

INSERT INTO evaluation_rule VALUES
(seq_rule.NEXTVAL, 'Cost Effectiveness',
'Expected benefits in relation to the estimated cost', 15, 'Y');

COMMIT;
