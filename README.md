# TW-POC

## Prerequisites

1. **Homebrew installed**:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

2. Snowflake access with a user/role that can create roles, warehouses, and grant privileges.

---

## Step 1: Apply Snowflake Grants

Run the following **in Snowflake** using a role with sufficient privileges:

```sql
-- 1. Create DataHub role
CREATE OR REPLACE ROLE DataHubRole;

-- 2. Warehouse privileges
GRANT OPERATE, USAGE ON WAREHOUSE COMPUTE_WH TO ROLE DataHubRole;

-- 3. Database & schema access
GRANT USAGE ON DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;
GRANT USAGE ON ALL SCHEMAS IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;
GRANT USAGE ON FUTURE SCHEMAS IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;

-- 4. Streams
GRANT SELECT ON ALL STREAMS IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;
GRANT SELECT ON FUTURE STREAMS IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;

-- 5. Tables & views (references for metadata)
GRANT REFERENCES ON ALL TABLES IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;
GRANT REFERENCES ON FUTURE TABLES IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;
GRANT REFERENCES ON ALL EXTERNAL TABLES IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;
GRANT REFERENCES ON FUTURE EXTERNAL TABLES IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;
GRANT REFERENCES ON ALL VIEWS IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;
GRANT REFERENCES ON FUTURE VIEWS IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;

-- 6. Monitor dynamic tables (Enterprise Edition)
GRANT MONITOR ON ALL DYNAMIC TABLES IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;
GRANT MONITOR ON FUTURE DYNAMIC TABLES IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;

-- 7. Profiling / classification (select privileges)
GRANT SELECT ON ALL TABLES IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;
GRANT SELECT ON FUTURE TABLES IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;
GRANT SELECT ON ALL EXTERNAL TABLES IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;
GRANT SELECT ON FUTURE EXTERNAL TABLES IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;
GRANT SELECT ON ALL DYNAMIC TABLES IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;
GRANT SELECT ON FUTURE DYNAMIC TABLES IN DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;

-- 8. Imported privileges
GRANT IMPORTED PRIVILEGES ON DATABASE DATAHUB_DATABASE TO ROLE DataHubRole;

-- 9. Optional: schema-specific future tables
GRANT SELECT, REFERENCES ON FUTURE TABLES IN SCHEMA DATAHUB_DATABASE.SAMPLE_DATA TO ROLE DataHubRole;
```

> Replace `DATAHUB_DATABASE` and `SAMPLE_DATA` and `DataHubRole` with your Snowflake database/schema/your role.

---

## Step 2: Update `snowflake_to_datahub.yml`

Update the YAML in your config directory (`~/Documents/DATAHUB/snowflake_to_datahub.yml` by default) to reflect your Snowflake credentials and role:

```yaml
source:
  type: snowflake
  config:
    account_id: ${SNOWFLAKE_ACCOUNT_IDENTIFIER}   # e.g., "xyz12345"
    username: ${SNOWFLAKE_USER}                 # e.g., "datahub_user"
    password: ${SNOWFLAKE_PASSWORD}             # e.g., "mypassword"
    role: ${SNOWFLAKE_DATAHUB_ROLE}             # e.g., "DataHubRole"
    warehouse: ${SNOWFLAKE_WAREHOUSE}           # e.g., "COMPUTE_WH"
    include_tables: true
    include_views: true
    include_table_lineage: true
    include_view_lineage: true
    profiling:
      enabled: true
      profile_table_level_only: true
    stateful_ingestion:
      enabled: true
    start_time: -30d

pipeline_name: "urn:li:dataHubIngestionSource:YOUR_PIPELINE_UUID"

sink:
  type: datahub-rest
  config:
    server: "http://localhost:8080"
```

> Replace `YOUR_PIPELINE_UUID` with a unique UUID.

---

## Step 3: Run the Setup Script in Terminal

1. Make the script executable:

```bash
chmod +x setup_datahub.sh
```

2. Run the script (optional: provide config folder):

```bash
./setup_datahub.sh /path/to/DATAHUB/
```

Example:

```bash
./setup_datahub.sh /Users/riteshd/Documents/Repo/repo-poc/TW-POC/DATAHUB
```

* Default config folder: `~/Documents/DATAHUB`
* The script will:

  * Install `uv` and Python 3.11
  * Create & activate a virtual environment
  * Install DataHub CLI with Snowflake
  * Install Colima & Docker
  * Start DataHub via Docker quickstart
  * Run Snowflake ingestion automatically

---

## Step 4: Verify DataHub

* Open [http://localhost:9002](http://localhost:9002) in your browser.
* Check datasets, tables, views, and lineage.

