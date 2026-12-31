CREATE TABLE rule_set (
                          id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
                          version      INTEGER     NOT NULL UNIQUE,
                          active       BOOLEAN     NOT NULL DEFAULT FALSE,
                          created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Only one rule set can be active at a time
CREATE UNIQUE INDEX uq_rule_set_active ON rule_set (active) WHERE active;

CREATE TABLE rule (
                      id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
                      rule_set_id  BIGINT         NOT NULL REFERENCES rule_set (id),
                      code         VARCHAR(50)    NOT NULL,
                      threshold    NUMERIC(12, 4) NOT NULL,
                      on_failure   VARCHAR(20)    NOT NULL CHECK (on_failure IN ('REJECT', 'REVIEW')),
                      UNIQUE (rule_set_id, code)
);

CREATE TABLE loan_application (
                                  id                     UUID PRIMARY KEY,
                                  applicant_name         VARCHAR(150)   NOT NULL,
                                  date_of_birth          DATE           NOT NULL,
                                  monthly_income         NUMERIC(12, 2) NOT NULL CHECK (monthly_income > 0),
                                  monthly_debt_payments  NUMERIC(12, 2) NOT NULL CHECK (monthly_debt_payments >= 0),
                                  employment_months      INTEGER        NOT NULL CHECK (employment_months >= 0),
                                  requested_amount       NUMERIC(12, 2) NOT NULL CHECK (requested_amount > 0),
                                  term_months            INTEGER        NOT NULL CHECK (term_months BETWEEN 6 AND 120),
                                  created_at             TIMESTAMPTZ    NOT NULL DEFAULT now()
);

CREATE TABLE decision (
                          id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
                          application_id  UUID        NOT NULL UNIQUE REFERENCES loan_application (id),
                          rule_set_id     BIGINT      NOT NULL REFERENCES rule_set (id),
                          outcome         VARCHAR(20) NOT NULL CHECK (outcome IN ('APPROVED', 'REJECTED', 'MANUAL_REVIEW')),
                          decided_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX ix_decision_outcome ON decision (outcome);

CREATE TABLE rule_result (
                             id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
                             decision_id   BIGINT         NOT NULL REFERENCES decision (id),
                             rule_code     VARCHAR(50)    NOT NULL,
                             actual_value  NUMERIC(14, 4) NOT NULL,
                             threshold     NUMERIC(12, 4) NOT NULL,
                             passed        BOOLEAN        NOT NULL,
                             UNIQUE (decision_id, rule_code)
);

INSERT INTO rule_set (version, active) VALUES (1, TRUE);

INSERT INTO rule (rule_set_id, code, threshold, on_failure)
SELECT rs.id, r.code, r.threshold, r.on_failure
FROM rule_set rs
         CROSS JOIN (VALUES
                         ('MIN_AGE',               18.00,   'REJECT'),
                         ('MIN_INCOME',            1000.00, 'REJECT'),
                         ('MAX_DTI',               0.50,    'REJECT'),
                         ('REVIEW_DTI',            0.35,    'REVIEW'),
                         ('MIN_EMPLOYMENT_MONTHS', 6.00,    'REVIEW')
) AS r (code, threshold, on_failure)
WHERE rs.version = 1;