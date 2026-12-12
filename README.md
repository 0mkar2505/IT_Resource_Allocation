# IT Resource Allocation (Transparency)

This Oracle database project records IT resource requests, departmental reviews, weighted evaluations, funding decisions, and their history for a pharmaceutical organization.

The Vice President determines the annual IT budget. IT records the allocation and earmarks the portion for branch accounting systems and head-office connectivity. Department HODs assess requests from their departments. IT administrators score eligible requests, and the database decides whether discretionary funds should be committed or the request should be rejected or escalated.

The project uses Oracle SQL, PL/SQL, and SQL*Plus for Windows. Reporting is available through database objects and queries. Frontend reporting and decisions made by the VP after escalation are outside the current scope.

## Prerequisites

- Oracle Database, the Windows SQL*Plus client, and a connection to a dedicated application schema. Use the database service or TNS alias supplied by your instructor or DBA.
- The schema needs `CREATE SESSION`, `CREATE TABLE`, `CREATE SEQUENCE`, `CREATE PROCEDURE`, `CREATE TRIGGER`, `CREATE VIEW`, and `CREATE SYNONYM`, plus tablespace quota for the tables and indexes.
- Start SQL*Plus from the project root. Keep the `logs` directory present and writable. The master scripts reject SYS and SYSTEM and require the session user's own schema. Use a fresh schema for each complete demonstration.

## Project layout

```text
IT-Resource-Allocation/
|-- reference/
|   |-- PROJECT.txt
|-- database/
|   |-- 01_schema_and_seed.sql
|   |-- 02_verify_setup.sql
|   |-- 03_budget_scoring_functions.sql
|   |-- 04_request_lifecycle.sql
|   |-- 05_evaluation_engine.sql
|   |-- 06_trigger_and_package.sql
|   |-- 07_reporting_objects.sql
|-- demo/
|   |-- 08_request_workflow.sql
|   |-- 09_transaction_handling.sql
|   |-- 10_business_rule_testing.sql
|   |-- 11_report_queries.sql
|   |-- 12_final_verification.sql
|-- concurrency/
|   |-- setup.sql
|   |-- session_a.sql
|   |-- session_b.sql
|-- logs/
|   |-- .gitkeep
|-- install.sql
|-- demo.sql
|-- run_all.sql
|-- README.md
|-- MODULE_OWNERSHIP.md
```

| SQL file | Responsibility |
|---|---|
| `database/01_schema_and_seed.sql` | Creates the 12 tables and 12 sequences, assigns HODs, and commits the original reference data. |
| `database/02_verify_setup.sql` | Lists project tables and sequences, displays seed data, and asserts counts, active weights and initial budget. |
| `database/03_budget_scoring_functions.sql` | Installs and checks the budget and scoring functions. Displays the initial budget through the actual function. |
| `database/04_request_lifecycle.sql` | Installs and checks request submission and HOD review. |
| `database/05_evaluation_engine.sql` | Installs and checks scoring, stored-evaluation finalization, budget locking, decisions, and related records. |
| `database/06_trigger_and_package.sql` | Installs and checks the status transition trigger and the package specification and body. |
| `database/07_reporting_objects.sql` | Installs and verifies the explicit cursor procedure, view, request-by-employee index, and synonym. |
| `demo/08_request_workflow.sql` | Creates and verifies the original four requests, then displays ranking, a commitment, and reporting through the view and synonym. |
| `demo/09_transaction_handling.sql` | Verifies savepoint rollback, committed finalization, and sequential budget protection using temporary requests. |
| `demo/10_business_rule_testing.sql` | Verifies original decision cases, scores 69 through 71, and expected application errors. Commits successful test data. |
| `demo/11_report_queries.sql` | Supplies read-only work queues, commitment totals, priority ranking, and audit details. |
| `demo/12_final_verification.sql` | Checks actual versus expected objects, requests, scores, audit records, commitments, and balances. |
| `concurrency/setup.sql` | Commits two evaluated fixture requests for the optional 2099 budget test. |
| `concurrency/session_a.sql` | Approves fixture A and leaves its transaction open while it holds the budget row lock. |
| `concurrency/session_b.sql` | Attempts fixture B's finalization, verifies escalation after the lock is released, and commits it. |
| `install.sql` | Checks for a fresh schema and runs modules 01–07 in dependency order. |
| `demo.sql` | Checks that the installed schema has zero requests and runs modules 08–12. |
| `run_all.sql` | Checks the connection and schema, spools the full run, installs, demonstrates and verifies. |

## Run the complete project

From the Windows workspace that contains the project folder, start SQL*Plus in PowerShell.

```powershell
Set-Location -LiteralPath '.\IT-Resource-Allocation'
sqlplus /nolog
```

At the SQL*Plus prompt, replace the placeholders with the dedicated schema and database service. Enter the password when SQL*Plus prompts for it.

```sql
CONNECT your_schema@//your_host:1521/your_pdb_service
@run_all.sql
```

Use `CONNECT your_schema@your_tns_alias` if your connection uses a TNS alias. A successful run displays `Final verification passed.` and writes `logs/run_all.log`. The log is replaced when a new complete run reaches the spool command.

Both master scripts stop on SQL or operating-system errors. Compilation checks query `USER_OBJECTS` and `USER_ERRORS` because successful creation can still leave a PL/SQL object invalid. Oracle DDL and the scripts' explicit commits persist completed steps. After an interrupted run, a fresh schema is the starting point for a complete rerun. [Oracle SQL*Plus script execution](https://docs.oracle.com/en/database/oracle/oracle-database/26/sqpug/using-scripts-in-SQL-Plus.html)

## Install separately or run individual modules

Connect as above, then use `@install.sql` to install and verify the database. Run `@demo.sql` when ready to create the demonstration requests. You can use `@demo/11_report_queries.sql` and `@demo/12_final_verification.sql` again after a successful demonstration.

For a module-by-module live run in a fresh schema, use the same SQL*Plus session and initialize it before running scripts in order.

```sql
WHENEVER OSERROR EXIT FAILURE ROLLBACK
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET SERVEROUTPUT ON SIZE UNLIMITED
SET AUTOCOMMIT OFF
SET DEFINE OFF
SET SQLBLANKLINES OFF
SET LINESIZE 180
SET PAGESIZE 50
@database/01_schema_and_seed.sql
@database/02_verify_setup.sql
@database/03_budget_scoring_functions.sql
@database/04_request_lifecycle.sql
@database/05_evaluation_engine.sql
@database/06_trigger_and_package.sql
@database/07_reporting_objects.sql
@demo/08_request_workflow.sql
@demo/09_transaction_handling.sql
@demo/10_business_rule_testing.sql
@demo/11_report_queries.sql
@demo/12_final_verification.sql
```

Each module can be called directly once its preceding dependencies and data are in place. Use `install.sql` or `run_all.sql` for the automated fresh-schema checks.

## Workflow and scoring

An employee's request starts in `PENDING_HOD`. A HOD submitting their own request starts at `PENDING_EVALUATION`. An approving HOD moves an employee request to `PENDING_EVALUATION`. A rejecting HOD moves it to `REJECTED`. An authorized IT administrator records a score, moving the request to `EVALUATED`. Final processing moves it to `APPROVED`, `REJECTED`, or `ESCALATED`.

| Evaluation criterion | Weight |
|---|---:|
| Business Value | 25 |
| Urgency | 20 |
| Productivity Improvement | 20 |
| Compliance and Risk | 20 |
| Cost Effectiveness | 15 |
| **Total** | **100** |

Each rating is an integer from 1 to 5. Each criterion contributes `(rating / 5) * weight`. The five contributions are summed. Scores of 70 or more are GOOD. Lower scores are POOR.

| Score | Budget | Seniority | Result |
|---|---|---|---|
| GOOD | Sufficient | Any | APPROVED |
| GOOD | Insufficient | Any | ESCALATED |
| POOR | Either | Senior | ESCALATED |
| POOR | Either | Non-senior | REJECTED |

Use `evaluate_request(..., p_finalize => 'N')` to score a request and leave it in `EVALUATED`. To finalize it later, pass its request ID and the IT evaluator ID, leaving the rating arguments at their defaults. The procedure reads the stored score and category.

## Expected demonstration results

The 2026 seed allocates INR 9,000,000 and earmarks INR 3,000,000, leaving INR 6,000,000 initially available.

| Stage | Expected result |
|---|---|
| Initial workflow | Five computers approved at 85. The three pending scores rank Security Software 93, Office Laptops 80 and Network Switches 72. INR 5,750,000 remains. |
| Temporary finalization | Security Software approves and lowers the balance to INR 5,600,000. Rolling back restores EVALUATED status and INR 5,750,000. |
| Committed finalization | Security Software approves permanently and the balance is INR 5,600,000. |
| Sequential protection | Two requests each cost INR 3,360,000. Only the first is approved. The balance is INR 2,240,000 before rollback and INR 5,600,000 after rollback. |
| Business rules | Rating 6 raises ORA-20014, and an invalid status transition raises ORA-20019. Scores 69, 70, and 71 produce rejection, approval, and approval for the original non-senior fixtures with sufficient funds. |

| Final requests | Count |
|---|---:|
| Approved | 4 |
| Rejected | 3 |
| Escalated | 3 |
| Evaluated and awaiting final processing | 2 |
| **Total** | **12** |

| Approved resource | Commitment (INR) |
|---|---:|
| Five computers | 250,000 |
| Security Software | 150,000 |
| Office Printer | 25,000 |
| Office Keyboard | 5,000 |
| **Total committed** | **430,000** |
| **Remaining discretionary budget** | **5,570,000** |

Office Laptops and Network Switches remain in the priority queue, in that order.

## Transactions and budget protection

`get_available_budget` computes the allocated amount minus the earmarked amount and actual commitments in `budget_transaction`. The business procedures use savepoints so they can roll back their own work when an error occurs. The caller controls when to commit. Approval status, its budget commitment, and its decision log are written in the same transaction.

During finalization, `evaluate_request` locks the annual budget row with `SELECT ... FOR UPDATE`, then calls `get_available_budget`. In Oracle's default READ COMMITTED isolation level, waiting sessions see the committed change to available funds when they recalculate. The sequential test in module 09 runs both finalizations in one session. A separate two-terminal exercise shows the lock wait.

## Optional two-terminal concurrency exercise

Use a separate dedicated test schema with `@install.sql` already completed. The two terminals must connect to the same schema and service using fresh SQL*Plus sessions with the default READ COMMITTED isolation level. The fixture uses financial year 2099 with INR 100,000 and two evaluated requests costing INR 60,000 each. You can also use an unused 2099 in the main schema after completing the standard demonstration. This adds persistent fixture rows, so the 12-request final verification is intended to run before that fixture is created.

1. Launch terminal A in the project root, connect to the test schema as shown above, and run the setup followed by the first finalization.

   ```sql
   @concurrency/setup.sql
   @concurrency/session_a.sql
   ```

2. Leave terminal A open at its SQL prompt with the approval uncommitted. In terminal B, launch SQL*Plus from the same project root, connect to the same schema, and run the second finalization. Terminal B is expected to wait for terminal A's budget row lock.

   ```sql
   @concurrency/session_b.sql
   ```

3. While terminal B is waiting, return to terminal A and enter the following.

   ```sql
   COMMIT;
   ```

4. Return to terminal B. The procedure is expected to continue, see the INR 40,000 balance, and escalate fixture B for insufficient funds. The script asserts that the test budget has one commitment of INR 60,000 and then commits the escalation.

The scripts implement and check the expected post-commit results. Observing the wait requires the two sessions above. No simultaneous Oracle execution was recorded during this modularization.

## Academic ownership

| Module | Main responsibility |
|---|---|
| 1 | Weighted evaluation and budget allocation engine |
| 2 | Relational schema, integrity constraints and seed data |
| 3 | Submission, HOD review and request workflow |
| 4 | Reporting queries, cursor, view, index, sequences and synonym |
| 5 | Transactions, package, trigger, edge cases and concurrency |

Ownership and database execution order are independent. [Module ownership and relational design](MODULE_OWNERSHIP.md)

## Source preservation and implementation changes

- `reference/PROJECT.txt` contains the spool transcript supplied in the chat. The original disk file was unavailable. The reference preserves the transcript through the final SQL*Plus prompt and excludes the message that followed it.
- The 12 table definitions, circular foreign key, 12 sequences, seed statements, and all stored object definitions were extracted from the spool. SQL*Plus prompts, continuation line numbers, blank lines inside statements, and execution output were removed from executable modules. The business procedure logic, evaluation weights, threshold, and decision precedence were preserved.
- The status trigger is installed before the first demonstration request. The original first workflow therefore also runs with its valid transitions enforced.
- Demonstrations keep the spool's sample requests and ratings. They capture request IDs from the session's sequence or stored request and catch expected errors by exact code. Setup, compilation, workflow, transaction and final reconciliation checks now fail on mismatches.
- Module 10 explicitly commits the final successful business-rule cases. The spool showed the final results in the session before closing the spool and omitted that commit.
- The optional concurrency fixture and the read-only report collection supplement the original execution. Static checks matched all original database statements and demo inputs and independently reconciled the budget. An offline Windows SQL*Plus 23 smoke test exercised client commands, relative script paths and spooling. Live Oracle compilation and execution still require a dedicated Oracle connection.

## Known limitations

- The procedures are the controlled interface for business operations. The trigger guards status updates and leaves other direct table writes possible for accounts with the relevant privileges.
- The scoring engine expects the five named active criteria and a combined applied weight of 100. Budget amounts are read from configuration rows, and the classroom scripts target the original 2026 data.
- Oracle sequences can consume values during rolled-back work. Request IDs can therefore have gaps.
- Escalation records represent referral for VP consideration. The implemented workflow ends at referral.
