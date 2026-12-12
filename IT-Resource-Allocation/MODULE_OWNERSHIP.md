# Academic module ownership

Execution follows database dependencies. Each owner presents their assigned code and explains the shared boundaries. The runnable sequence is in the [README](README.md).

| Module | Presentation responsibility | Implementation files |
|---|---|---|
| 1. Weighted Evaluation & Budget Allocation Engine | Explain `calculate_score`, `get_available_budget`, rating validation, weights and score classification. Trace the decision precedence through budget sufficiency and the seniority exception. | `database/03_budget_scoring_functions.sql`, `database/05_evaluation_engine.sql` |
| 2. Relational Database Design | Explain the 12 tables, their relationships, normalization, integrity constraints, and the original seed data. Show the dependency order of departments, employees and HOD assignments. | `database/01_schema_and_seed.sql`, `database/02_verify_setup.sql` |
| 3. Request Lifecycle Procedures | Trace `submit_request` and `review_request`. Explain submission validation, previous rejected request references, review authorization, HOD bypass and the related status updates. | `database/04_request_lifecycle.sql`, `demo/08_request_workflow.sql` |
| 4. SQL Reporting & Database Objects | Walk through the explicit cursor, reporting view, employee index, sequences, synonym, report queries and final reconciliation. Show how the view includes requests still awaiting a score. | Sequence definitions in `database/01_schema_and_seed.sql`, `database/07_reporting_objects.sql`, `demo/11_report_queries.sql`, `demo/12_final_verification.sql` |
| 5. PL/SQL Transaction Control & Automation | Explain the status trigger, package wrappers, exception handling, savepoints, commits and the budget row lock. Present the sequential protection, negative tests, and optional two-session test. | Transaction control in `database/05_evaluation_engine.sql`, `database/06_trigger_and_package.sql`, `demo/09_transaction_handling.sql`, `demo/10_business_rule_testing.sql`, `concurrency/*.sql` |

## Relational design

| Relationship | How the schema enforces it |
|---|---|
| Department, employee and HOD | Employees reference their department. The composite department-to-HOD foreign key points to an employee in the same department. The department table is created first, then the employee table, then the HOD foreign key is added. |
| Request, requester, department, category and budget | Each request references one row of each kind. The submission procedure derives the department from the requester. The optional self-reference points to a previous request, which the procedure checks was rejected and belongs to the same employee. |
| Request and HOD review | A unique request foreign key permits at most one review. The review procedure checks that the reviewer is the correct HOD. |
| Request and evaluation | A unique request foreign key permits at most one evaluation. The evaluation separately references the IT evaluator. |
| Evaluation and rule results | Each result references an evaluation and a rule. The composite unique constraint permits one result per rule and evaluation. The virtual awarded score uses the recorded rating and applied weight. |
| Request, budget commitment and escalation | A request can have at most one commitment and at most one escalation record. The evaluation procedure creates the record appropriate to its final decision. |
| Request and decision history | A request can have multiple decision records. The history records stage, status and explanation, and captures available funds and seniority at final decision time. |

The schema stores shared employee, department, category and rule descriptions in their own tables, with foreign keys from operational records. Each criterion result is a separate row linked to the evaluation and rule. Applied weights and the threshold are stored with the evaluation data so earlier decisions remain explainable. The awarded score is derived by a virtual column, and the available balance is derived from allocation data and commitments.

## Shared demonstrations

- Module 1 covers the decision rules that modules 3 and 5 exercise in the demo.
- Module 2 covers sequence definitions within the schema file. Module 4 explains how those sequences allocate IDs and why gaps remain after rollback.
- Module 4 uses stored statuses, rule results and commitments produced by the procedures. Module 5 explains the transaction boundaries that keep those records consistent.
